"""UncertaintyDetector (T-13): flags vague, missing, unclear, or conflicting items."""

from __future__ import annotations

import logging
import time
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
from pathlib import Path

from pydantic import BaseModel, Field, ValidationError
from strands import Agent
from strands.models import BedrockModel

from app.models.recipe import (
    Transcript,
    Uncertainty,
    UncertaintyState,
    UncertaintyType,
)

from .config import get_bedrock_model
from .extraction import ExtractedRecipe, _format_transcript

logger = logging.getLogger(__name__)

_PROMPT_PATH = Path(__file__).resolve().parent / "prompts" / "uncertainty.md"
_AGENT_TIMEOUT_S = 45.0
_MAX_ATTEMPTS = 2


class UncertaintyList(BaseModel):
    """Structured output wrapper for UncertaintyDetector."""

    uncertainties: list[Uncertainty] = Field(default_factory=list)


def _load_system_prompt() -> str:
    return _PROMPT_PATH.read_text(encoding="utf-8")


def _validate_and_normalize(
    uncertainties: list[Uncertainty],
    extracted: ExtractedRecipe,
    transcript: Transcript,
) -> list[Uncertainty]:
    """Validate targets/options/types and enforce sequential IDs and open state."""
    ingredient_map = {ing.id: ing for ing in extracted.ingredients}
    step_map = {step.id: step for step in extracted.steps}
    segment_map = {seg.id: seg for seg in transcript.segments}

    normalized: list[Uncertainty] = []
    for idx, unc in enumerate(uncertainties, start=1):
        if unc.type == UncertaintyType.audio_video_mismatch:
            raise ValueError(
                "UncertaintyDetector must not emit audio_video_mismatch for audio-only input."
            )

        if unc.target.kind == "ingredient":
            target = ingredient_map.get(unc.target.id)
            if target is None:
                raise ValueError(
                    f"Uncertainty target ingredient id '{unc.target.id}' does not exist "
                    f"in ExtractedRecipe (valid: {sorted(ingredient_map)})."
                )
            fallback_ts = target.timestamp_s
        else:
            target = step_map.get(unc.target.id)
            if target is None:
                raise ValueError(
                    f"Uncertainty target step id '{unc.target.id}' does not exist "
                    f"in ExtractedRecipe (valid: {sorted(step_map)})."
                )
            fallback_ts = target.start_s

        if not (2 <= len(unc.options) <= 4):
            raise ValueError(
                f"Uncertainty for '{unc.target.id}' must have 2 to 4 options, "
                f"got {len(unc.options)}."
            )

        evidence = unc.evidence
        timestamp_s = evidence.timestamp_s
        if evidence.segment_id and evidence.segment_id in segment_map:
            if timestamp_s is None:
                timestamp_s = segment_map[evidence.segment_id].start_s
        elif timestamp_s is None:
            timestamp_s = fallback_ts

        normalized_options = [
            opt.model_copy(update={"id": f"opt_{opt_idx}"})
            for opt_idx, opt in enumerate(unc.options, start=1)
        ]
        normalized.append(
            unc.model_copy(
                update={
                    "id": f"unc_{idx}",
                    "state": UncertaintyState.open,
                    "options": normalized_options,
                    "evidence": evidence.model_copy(
                        update={"timestamp_s": timestamp_s, "frame_t_s": None}
                    ),
                    "resolution": None,
                }
            )
        )

    return normalized


def _link_uncertainties(
    extracted: ExtractedRecipe,
    uncertainties: list[Uncertainty],
) -> None:
    """Attach each uncertainty.id back onto its target ingredient or step."""
    for ing in extracted.ingredients:
        ing.uncertainty_ids = []
    for step in extracted.steps:
        step.uncertainty_ids = []

    ingredient_map = {ing.id: ing for ing in extracted.ingredients}
    step_map = {step.id: step for step in extracted.steps}

    for unc in uncertainties:
        target = (
            ingredient_map.get(unc.target.id)
            if unc.target.kind == "ingredient"
            else step_map.get(unc.target.id)
        )
        if target is not None and unc.id not in target.uncertainty_ids:
            target.uncertainty_ids.append(unc.id)


def _invoke_uncertainty_agent(
    model: BedrockModel,
    system_prompt: str,
    user_prompt: str,
) -> UncertaintyList:
    agent = Agent(
        model=model,
        system_prompt=system_prompt,
        structured_output_model=UncertaintyList,
        callback_handler=None,
    )
    result = agent(user_prompt)
    output = result.structured_output
    if output is None:
        raise ValueError("UncertaintyDetector returned empty structured_output.")
    if isinstance(output, UncertaintyList):
        return output
    return UncertaintyList.model_validate(output)


def detect_uncertainties(
    extracted: ExtractedRecipe,
    transcript: Transcript,
) -> list[Uncertainty]:
    """Detect uncertainties in an extracted recipe and link IDs to targets.

    Returns the normalized list of open `Uncertainty` objects and updates
    `ingredient.uncertainty_ids` / `step.uncertainty_ids` on `extracted` in place.
    Follows `technical-requirement.md §7` reliability rules: 45 s timeout,
    one retry on validation error, and metadata-only INFO logging.
    """
    system_prompt = _load_system_prompt()
    formatted_transcript = _format_transcript(transcript)
    recipe_json = extracted.model_dump_json(indent=2)
    base_prompt = (
        "Inspect the ExtractedRecipe and original Transcript below. "
        "Flag every vague_quantity, missing_quantity, unclear_step, or inconsistency. "
        "Do NOT flag missing base_servings, clear exact/approx quantities, or emit "
        "audio_video_mismatch. Keep state='open', resolution=null, frame_t_s=null, "
        "all LocalizedText.hi fields null, and provide 2 to 4 practical options per item.\n\n"
        f"## ExtractedRecipe\n```json\n{recipe_json}\n```\n\n"
        f"## Transcript\n{formatted_transcript}"
    )

    model = get_bedrock_model()
    last_error: Exception | None = None
    prompt = base_prompt

    for attempt in range(1, _MAX_ATTEMPTS + 1):
        started = time.perf_counter()
        try:
            with ThreadPoolExecutor(max_workers=1) as executor:
                future = executor.submit(
                    _invoke_uncertainty_agent, model, system_prompt, prompt
                )
                detected = future.result(timeout=_AGENT_TIMEOUT_S)

            normalized = _validate_and_normalize(
                detected.uncertainties, extracted, transcript
            )
            _link_uncertainties(extracted, normalized)

            latency_ms = int((time.perf_counter() - started) * 1000)
            logger.info(
                "uncertainty_detection_complete attempt=%d input_chars=%d "
                "uncertainties=%d latency_ms=%d",
                attempt,
                len(prompt),
                len(normalized),
                latency_ms,
            )
            return normalized

        except (FuturesTimeoutError, ValidationError, ValueError) as exc:
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "uncertainty_detection_failed attempt=%d error_type=%s latency_ms=%d",
                attempt,
                type(exc).__name__,
                latency_ms,
            )
            if attempt < _MAX_ATTEMPTS:
                prompt = (
                    f"{base_prompt}\n\n"
                    "The previous attempt failed validation with the following error. "
                    f"Fix it and return a valid UncertaintyList:\n{exc}"
                )

    raise RuntimeError(
        f"UncertaintyDetector failed after {_MAX_ATTEMPTS} attempts: {last_error}"
    ) from last_error
