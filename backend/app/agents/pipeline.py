"""Agent pipeline (T-25): extract -> detect uncertainties -> translate."""

from __future__ import annotations

import logging
import time
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
from datetime import datetime, timezone
from typing import Callable, Literal, TypeVar

from pydantic import ValidationError

from app.models.recipe import (
    LocalizedText,
    Recipe,
    RecipeKind,
    RecipeStatus,
    Transcript,
    Uncertainty,
    UncertaintyEvidence,
    UncertaintyState,
    UncertaintyTarget,
    UncertaintyType,
)

from .extraction import ExtractedRecipe, extract_recipe
from .translator import translate_recipe_to_hindi
from .uncertainty import detect_uncertainties

logger = logging.getLogger(__name__)

T = TypeVar("T")

STAGE_TIMEOUT_S = 45.0
_MAX_ATTEMPTS = 2
_FALLBACK_MESSAGE = (
    "Couldn't read this part clearly — please review the recording and confirm."
)


def _infer_source_language(language_code: str) -> Literal["en", "hi"]:
    return "hi" if language_code.lower().startswith("hi") else "en"


def _compute_status(uncertainties: list[Uncertainty]) -> RecipeStatus:
    return (
        RecipeStatus.needs_review
        if any(u.state == UncertaintyState.open for u in uncertainties)
        else RecipeStatus.ready
    )


def _run_stage(
    stage_name: str,
    fn: Callable[[], T],
    *,
    input_size: int,
    output_size_fn: Callable[[T], int],
    timeout_s: float = STAGE_TIMEOUT_S,
) -> T:
    """Execute one agent stage with timeout, one retry, and size/latency logs."""
    last_error: Exception | None = None

    for attempt in range(1, _MAX_ATTEMPTS + 1):
        started = time.perf_counter()
        try:
            with ThreadPoolExecutor(max_workers=1) as executor:
                future = executor.submit(fn)
                result = future.result(timeout=timeout_s)

            latency_ms = int((time.perf_counter() - started) * 1000)
            output_size = output_size_fn(result)
            logger.info(
                "pipeline_stage_ok stage=%s attempt=%d input_size=%d "
                "output_size=%d latency_ms=%d",
                stage_name,
                attempt,
                input_size,
                output_size,
                latency_ms,
            )
            return result

        except (FuturesTimeoutError, ValidationError, ValueError) as exc:
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "pipeline_stage_failed stage=%s attempt=%d error_type=%s "
                "input_size=%d latency_ms=%d",
                stage_name,
                attempt,
                type(exc).__name__,
                input_size,
                latency_ms,
            )
        except Exception as exc:  # noqa: BLE001 — surface safe fallback instead of crashing
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "pipeline_stage_error stage=%s attempt=%d error_type=%s "
                "input_size=%d latency_ms=%d",
                stage_name,
                attempt,
                type(exc).__name__,
                input_size,
                latency_ms,
            )
            # Individual agents already perform their own retry before raising RuntimeError.
            if isinstance(exc, RuntimeError):
                break

    assert last_error is not None
    raise last_error


def _build_fallback_uncertainty(
    transcript: Transcript,
    *,
    target_kind: Literal["ingredient", "step"] = "step",
    target_id: str = "step_1",
    unc_id: str = "unc_1",
) -> Uncertainty:
    first_seg = transcript.segments[0] if transcript.segments else None
    return Uncertainty(
        id=unc_id,
        type=UncertaintyType.inconsistency,
        state=UncertaintyState.open,
        target=UncertaintyTarget(kind=target_kind, id=target_id),
        question=LocalizedText(en=_FALLBACK_MESSAGE),
        options=[],
        evidence=UncertaintyEvidence(
            segment_id=first_seg.id if first_seg else None,
            timestamp_s=first_seg.start_s if first_seg else None,
            frame_t_s=None,
        ),
        resolution=None,
    )


def _extraction_size(extracted: ExtractedRecipe) -> int:
    return len(extracted.ingredients) + len(extracted.steps)


def _recipe_size(recipe: Recipe) -> int:
    return len(recipe.ingredients) + len(recipe.steps) + len(recipe.uncertainties)


def run_recipe_agents(
    transcript: Transcript,
    *,
    device_id: str = "local",
    source_language: Literal["en", "hi"] | None = None,
    display_language: Literal["en", "hi"] = "en",
) -> Recipe:
    """Run extraction -> uncertainty detection -> Hindi translation on a Transcript.

    Implements `technical-requirement.md §7` reliability rules: each stage runs
    with a 45 s timeout, 1 retry on validation/timeout failure, structured size
    and latency logging, and safe fallbacks instead of crashing.
    """
    pipeline_started = time.perf_counter()
    transcript_size = len(transcript.text)
    resolved_source_lang = source_language or _infer_source_language(
        transcript.language_code
    )
    fallback_uncertainties: list[Uncertainty] = []

    # 1. ExtractionAgent
    extraction_failed = False
    try:
        extracted = _run_stage(
            "extract_recipe",
            lambda: extract_recipe(transcript),
            input_size=transcript_size,
            output_size_fn=_extraction_size,
        )
    except Exception:  # noqa: BLE001
        extraction_failed = True
        logger.error("pipeline_fallback stage=extract_recipe action=empty_with_uncertainty")
        extracted = ExtractedRecipe(
            title=LocalizedText(en="Untitled Recipe"),
            base_servings=4,
            base_servings_assumed=True,
            ingredients=[],
            steps=[],
        )
        fallback_uncertainties.append(_build_fallback_uncertainty(transcript))

    # 2. UncertaintyDetector
    if extraction_failed or (not extracted.ingredients and not extracted.steps):
        uncertainties = fallback_uncertainties
    else:
        try:
            uncertainties = _run_stage(
                "detect_uncertainties",
                lambda: detect_uncertainties(extracted, transcript),
                input_size=transcript_size + _extraction_size(extracted),
                output_size_fn=len,
            )
        except Exception:  # noqa: BLE001
            logger.error(
                "pipeline_fallback stage=detect_uncertainties action=fallback_uncertainty"
            )
            if extracted.steps:
                unc = _build_fallback_uncertainty(
                    transcript,
                    target_kind="step",
                    target_id=extracted.steps[0].id,
                )
                extracted.steps[0].uncertainty_ids.append(unc.id)
                uncertainties = [unc]
            elif extracted.ingredients:
                unc = _build_fallback_uncertainty(
                    transcript,
                    target_kind="ingredient",
                    target_id=extracted.ingredients[0].id,
                )
                extracted.ingredients[0].uncertainty_ids.append(unc.id)
                uncertainties = [unc]
            else:
                uncertainties = []

    # 3. Build Recipe (canonical English)
    now = datetime.now(timezone.utc)
    recipe = Recipe(
        device_id=device_id,
        kind=RecipeKind.recorded,
        parent_recipe_ids=[],
        status=_compute_status(uncertainties),
        title=extracted.title,
        summary=None,
        source_language=resolved_source_lang,
        display_language=display_language,
        base_servings=extracted.base_servings,
        base_servings_assumed=extracted.base_servings_assumed,
        media=None,
        transcript=transcript.model_copy(deep=True),
        ingredients=extracted.ingredients,
        steps=extracted.steps,
        uncertainties=uncertainties,
        user_overrides=[],
        created_at=now,
        updated_at=now,
    )

    # 4. TranslatorAgent (keep English recipe intact if translation fails)
    try:
        recipe = _run_stage(
            "translate_recipe_to_hindi",
            lambda: translate_recipe_to_hindi(recipe),
            input_size=_recipe_size(recipe),
            output_size_fn=_recipe_size,
        )
    except Exception:  # noqa: BLE001
        logger.error("pipeline_fallback stage=translate_recipe_to_hindi action=keep_english")

    recipe.status = _compute_status(recipe.uncertainties)
    total_ms = int((time.perf_counter() - pipeline_started) * 1000)
    logger.info(
        "pipeline_complete status=%s ingredients=%d steps=%d uncertainties=%d total_ms=%d",
        recipe.status.value,
        len(recipe.ingredients),
        len(recipe.steps),
        len(recipe.uncertainties),
        total_ms,
    )
    return recipe
