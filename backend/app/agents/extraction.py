"""ExtractionAgent (T-12, T-14): converts a Transcript into an ExtractedRecipe."""

from __future__ import annotations

import logging
import time
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
from pathlib import Path

from pydantic import BaseModel, Field, ValidationError
from strands import Agent
from strands.models import BedrockModel

from app.models.recipe import Ingredient, LocalizedText, Qualifier, Step, Transcript

from .config import get_bedrock_model

logger = logging.getLogger(__name__)

_PROMPT_PATH = Path(__file__).resolve().parent / "prompts" / "extraction.md"
_AGENT_TIMEOUT_S = 45.0
_MAX_ATTEMPTS = 2


class ExtractedRecipe(BaseModel):
    """Structured extraction output matching backend-schema.md §3.2 (EN canonical)."""

    title: LocalizedText
    base_servings: int = Field(default=4, ge=1)
    base_servings_assumed: bool = True
    ingredients: list[Ingredient] = Field(default_factory=list)
    steps: list[Step] = Field(default_factory=list)


def _load_system_prompt() -> str:
    return _PROMPT_PATH.read_text(encoding="utf-8")


def _format_transcript(transcript: Transcript) -> str:
    """Render transcript segments with exact IDs and start/end timestamps."""
    lines = [f"Transcript language: {transcript.language_code}", "Segments:"]
    if transcript.segments:
        for seg in transcript.segments:
            lines.append(
                f"[{seg.id} | {seg.start_s:.1f}-{seg.end_s:.1f}] {seg.text}"
            )
    else:
        lines.append(transcript.text)
    return "\n".join(lines)


def _clean_optional_text(value: str | None) -> str | None:
    if value is None or value.strip().lower() == "null":
        return None
    return value


def _normalize_extracted_recipe(extracted: ExtractedRecipe) -> ExtractedRecipe:
    """Normalize common LLM quirks in extracted quantities and optional text fields."""
    extracted.title.hi = _clean_optional_text(extracted.title.hi)

    for ing in extracted.ingredients:
        qty = ing.quantity
        if qty.qualifier in (Qualifier.vague, Qualifier.missing):
            qty.value = None
        qty.vague_text = _clean_optional_text(qty.vague_text)

        ing.name.hi = _clean_optional_text(ing.name.hi)
        if ing.note is not None:
            cleaned_en = _clean_optional_text(ing.note.en)
            if cleaned_en is None:
                ing.note = None
            else:
                ing.note.en = cleaned_en
                ing.note.hi = _clean_optional_text(ing.note.hi)

    for step in extracted.steps:
        step.text.hi = _clean_optional_text(step.text.hi)
        if step.cue is not None:
            cleaned_en = _clean_optional_text(step.cue.en)
            if cleaned_en is None:
                step.cue = None
                step.cue_type = None
            else:
                step.cue.en = cleaned_en
                step.cue.hi = _clean_optional_text(step.cue.hi)

    return extracted


def _invoke_extraction_agent(
    model: BedrockModel,
    system_prompt: str,
    user_prompt: str,
) -> ExtractedRecipe:
    agent = Agent(
        model=model,
        system_prompt=system_prompt,
        structured_output_model=ExtractedRecipe,
        callback_handler=None,
    )
    result = agent(user_prompt)
    output = result.structured_output
    if output is None:
        raise ValueError("ExtractionAgent returned empty structured_output.")
    if isinstance(output, ExtractedRecipe):
        return output
    return ExtractedRecipe.model_validate(output)


def extract_recipe(transcript: Transcript) -> ExtractedRecipe:
    """Extract canonical English ingredients, steps, cues, and timestamps.

    Uses Strands `Agent` with `structured_output_model=ExtractedRecipe` and the
    shared Bedrock helper from `config.py`. Follows `technical-requirement.md §7`
    reliability rules: 45 s timeout per attempt, one retry on validation or
    structured-output error, and metadata-only INFO logging.
    """
    system_prompt = _load_system_prompt()
    formatted_transcript = _format_transcript(transcript)
    base_prompt = (
        "Extract the structured recipe from the cooking commentary transcript below. "
        "Follow every rule strictly: keep raw_phrase verbatim, copy exact timestamps, "
        "never invent missing or vague quantities, attach sensory cues to the step "
        "whose completion they signal (and leave cue=null when none is spoken), and "
        "keep all LocalizedText.hi fields as null.\n\n"
        f"{formatted_transcript}"
    )

    model = get_bedrock_model()
    last_error: Exception | None = None
    prompt = base_prompt

    for attempt in range(1, _MAX_ATTEMPTS + 1):
        started = time.perf_counter()
        try:
            with ThreadPoolExecutor(max_workers=1) as executor:
                future = executor.submit(
                    _invoke_extraction_agent, model, system_prompt, prompt
                )
                extracted = _normalize_extracted_recipe(
                    future.result(timeout=_AGENT_TIMEOUT_S)
                )

            latency_ms = int((time.perf_counter() - started) * 1000)
            logger.info(
                "extraction_complete attempt=%d segments=%d input_chars=%d "
                "ingredients=%d steps=%d cues=%d latency_ms=%d",
                attempt,
                len(transcript.segments),
                len(prompt),
                len(extracted.ingredients),
                len(extracted.steps),
                sum(1 for step in extracted.steps if step.cue is not None),
                latency_ms,
            )
            return extracted

        except (FuturesTimeoutError, ValidationError, ValueError) as exc:
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "extraction_attempt_failed attempt=%d error_type=%s latency_ms=%d",
                attempt,
                type(exc).__name__,
                latency_ms,
            )
            if attempt < _MAX_ATTEMPTS:
                prompt = (
                    f"{base_prompt}\n\n"
                    "The previous attempt failed validation with the following error. "
                    f"Fix it and return a valid ExtractedRecipe:\n{exc}"
                )

    raise RuntimeError(
        f"ExtractionAgent failed after {_MAX_ATTEMPTS} attempts: {last_error}"
    ) from last_error
