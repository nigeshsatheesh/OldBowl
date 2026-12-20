"""VisionVerifierAgent (T-30): verifies video frames against spoken recipe."""

from __future__ import annotations

import logging
import os
import re
import time
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
from pathlib import Path
from typing import Any, Literal, Sequence

from pydantic import BaseModel, Field, ValidationError
from strands import Agent
from strands.models import BedrockModel
from strands.types.content import ContentBlock

from app.models.recipe import (
    EstimatedQuantity,
    Frame,
    Ingredient,
    LocalizedText,
    Qualifier,
    QuantitySource,
    QuantityValue,
    Recipe,
    Stage,
    Uncertainty,
    UncertaintyEvidence,
    UncertaintyOption,
    UncertaintyState,
    UncertaintyTarget,
    UncertaintyType,
    Unit,
)

from .config import get_bedrock_model

logger = logging.getLogger(__name__)

_PROMPT_PATH = Path(__file__).resolve().parent / "prompts" / "vision.md"
_AGENT_TIMEOUT_S = 45.0
_MAX_ATTEMPTS = 2
MAX_FRAME_COUNT = 8
MISMATCH_THRESHOLD = 0.25

_VOLUME_TO_ML: dict[Unit, float] = {
    Unit.tsp: 5.0,
    Unit.tbsp: 15.0,
    Unit.cup: 240.0,
    Unit.ml: 1.0,
    Unit.l: 1000.0,
}

_WEIGHT_TO_G: dict[Unit, float] = {
    Unit.g: 1.0,
    Unit.kg: 1000.0,
}

_UNIT_HI: dict[Unit, str] = {
    Unit.tsp: "छोटा चम्मच",
    Unit.tbsp: "बड़ा चम्मच",
    Unit.cup: "कप",
    Unit.ml: "मिली",
    Unit.l: "लीटर",
    Unit.g: "ग्राम",
    Unit.kg: "किलो",
    Unit.piece: "टुकड़ा",
    Unit.pinch: "चुटकी",
    Unit.handful: "मुट्ठी",
    Unit.to_taste: "स्वादानुसार",
    Unit.other: "अन्य",
}

_HEDGE_WORDS = (
    "appear",
    "seems",
    "seem ",
    "looks like",
    "look like",
    "about ",
    "approx",
    "roughly",
    "around ",
    "estimate",
    "~",
)

_UNC_ID_RE = re.compile(r"^unc_(\d+)$")


# ---------------------------------------------------------------------------
# Structured output models
# ---------------------------------------------------------------------------


class EstimatedQuantityRecord(BaseModel):
    """Per-frame visual estimate returned by the vision model."""

    ingredient_id: str
    text: str
    estimated_value: float | None = Field(default=None, gt=0)
    estimated_unit: Unit | None = None


class FrameObservation(BaseModel):
    """Visual analysis for a single frame returned by the vision model."""

    frame_index: int = Field(ge=0)
    t_s: float
    stage: Stage = Stage.other
    observed_ingredients: list[str] = Field(default_factory=list)
    estimated_quantities: list[EstimatedQuantityRecord] = Field(default_factory=list)


class VisualMismatchCandidate(BaseModel):
    """Candidate audio-vs-video discrepancy emitted by the vision model."""

    ingredient_id: str
    frame_t_s: float
    mismatch_reason: Literal["quantity", "ingredient"] = "quantity"
    video_value: float | None = Field(default=None, gt=0)
    video_unit: Unit | None = None
    question: LocalizedText
    audio_label: LocalizedText | None = None
    video_label: LocalizedText | None = None
    custom_label: LocalizedText | None = None


class VisionAgentOutput(BaseModel):
    """Structured output wrapper returned by the Strands vision agent."""

    frame_observations: list[FrameObservation] = Field(default_factory=list)
    mismatches: list[VisualMismatchCandidate] = Field(default_factory=list)


class VisionVerificationResult(BaseModel):
    """Validated result ready for BE (T-49) to persist on `media.frames` & `uncertainties`."""

    frames: list[Frame] = Field(default_factory=list)
    uncertainties: list[Uncertainty] = Field(default_factory=list)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


def _load_system_prompt() -> str:
    return _PROMPT_PATH.read_text(encoding="utf-8")


def _resolve_frame_limit(frame_count_limit: int | None) -> int:
    if frame_count_limit is not None:
        return min(max(frame_count_limit, 1), MAX_FRAME_COUNT)
    raw = os.getenv("FRAME_COUNT", str(MAX_FRAME_COUNT))
    try:
        parsed = int(raw)
    except ValueError:
        parsed = MAX_FRAME_COUNT
    return min(max(parsed, 1), MAX_FRAME_COUNT)


def _detect_image_format(
    data: bytes,
    hint: str | None = None,
) -> Literal["png", "jpeg", "gif", "webp"]:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    if data.startswith(b"\xff\xd8\xff"):
        return "jpeg"
    if data.startswith((b"GIF87a", b"GIF89a")):
        return "gif"
    if len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "webp"

    if hint:
        ext = Path(hint).suffix.lower()
        if ext == ".png":
            return "png"
        if ext == ".gif":
            return "gif"
        if ext == ".webp":
            return "webp"
    return "jpeg"


def _normalize_input_frames(
    frames: Sequence[dict[str, Any] | Frame],
    limit: int,
) -> list[tuple[Frame, dict[str, Any]]]:
    """Validate and cap incoming frames to `limit`, preserving any inline extras."""
    normalized: list[tuple[Frame, dict[str, Any]]] = []
    for raw in list(frames)[:limit]:
        if isinstance(raw, Frame):
            normalized.append((raw.model_copy(deep=True), {}))
        elif isinstance(raw, dict):
            extras = {
                k: v for k, v in raw.items() if k in {"image_bytes", "path", "local_path"}
            }
            frame_payload = {
                "t_s": raw["t_s"],
                "s3_key": raw.get("s3_key", f"frames/{str(raw['t_s']).replace('.', '_')}.jpg"),
                "stage": raw.get("stage"),
                "observed_ingredients": raw.get("observed_ingredients", []),
                "estimated_quantities": raw.get("estimated_quantities", []),
            }
            normalized.append((Frame.model_validate(frame_payload), extras))
        else:
            raise TypeError(f"Unsupported frame item type: {type(raw).__name__}")
    return normalized


def _resolve_frame_bytes(
    frame: Frame,
    extras: dict[str, Any],
    image_bytes_by_key: dict[str, bytes] | None,
    image_paths_by_key: dict[str, str | Path] | None,
) -> bytes | None:
    if isinstance(extras.get("image_bytes"), (bytes, bytearray)):
        return bytes(extras["image_bytes"])

    lookup_keys = (frame.s3_key, str(frame.t_s))
    if image_bytes_by_key:
        for key in lookup_keys:
            if key in image_bytes_by_key and image_bytes_by_key[key]:
                return image_bytes_by_key[key]

    path_candidate: str | Path | None = extras.get("local_path") or extras.get("path")
    if path_candidate is None and image_paths_by_key:
        for key in lookup_keys:
            if key in image_paths_by_key:
                path_candidate = image_paths_by_key[key]
                break

    if path_candidate is not None:
        p = Path(path_candidate)
        if p.exists() and p.is_file():
            return p.read_bytes()
        logger.warning("vision_frame_path_missing s3_key=%s", frame.s3_key)
    return None


def _is_hedged(text: str) -> bool:
    lowered = text.lower()
    return any(token in lowered for token in _HEDGE_WORDS)


def _ensure_hedged_estimate(text: str) -> str:
    cleaned = text.strip()
    if not cleaned:
        return cleaned
    return cleaned if _is_hedged(cleaned) else f"about {cleaned}"


def _format_num(value: float) -> str:
    return f"{int(value)}" if float(value).is_integer() else f"{value:g}"


def _default_audio_label(ingredient: Ingredient) -> LocalizedText:
    qty = ingredient.quantity
    if qty.value is None:
        return LocalizedText(
            en=f"{ingredient.name.en} (audio)",
            hi=f"{ingredient.name.hi or ingredient.name.en} (ऑडियो)",
        )
    num = _format_num(qty.value)
    unit_hi = _UNIT_HI.get(qty.unit, qty.unit.value)
    return LocalizedText(
        en=f"{num} {qty.unit.value} (audio)",
        hi=f"{num} {unit_hi} (ऑडियो)",
    )


def _default_video_label(
    video_value: float | None,
    video_unit: Unit | None,
    ingredient: Ingredient,
) -> LocalizedText:
    if video_value is None or video_unit is None:
        return LocalizedText(
            en="Use what appears in video",
            hi="वीडियो में दिख रहा मान इस्तेमाल करें",
        )
    num = _format_num(video_value)
    unit_hi = _UNIT_HI.get(video_unit, video_unit.value)
    return LocalizedText(
        en=f"About {num} {video_unit.value} (video)",
        hi=f"लगभग {num} {unit_hi} (वीडियो)",
    )


def _default_custom_label() -> LocalizedText:
    return LocalizedText(en="My own", hi="अपना मान")


def _relative_difference(
    audio_value: float,
    audio_unit: Unit,
    video_value: float,
    video_unit: Unit,
) -> float | None:
    """Compute |video - audio| / |audio| using unit conversion when compatible."""
    if audio_value <= 0:
        return None
    if audio_unit == video_unit:
        return abs(video_value - audio_value) / audio_value
    if audio_unit in _VOLUME_TO_ML and video_unit in _VOLUME_TO_ML:
        a_ml = audio_value * _VOLUME_TO_ML[audio_unit]
        v_ml = video_value * _VOLUME_TO_ML[video_unit]
        return abs(v_ml - a_ml) / a_ml
    if audio_unit in _WEIGHT_TO_G and video_unit in _WEIGHT_TO_G:
        a_g = audio_value * _WEIGHT_TO_G[audio_unit]
        v_g = video_value * _WEIGHT_TO_G[video_unit]
        return abs(v_g - a_g) / a_g
    return None


def _match_segment_id(recipe: Recipe, timestamp_s: float | None) -> str | None:
    if recipe.transcript is None or not recipe.transcript.segments or timestamp_s is None:
        return None
    for seg in recipe.transcript.segments:
        if seg.start_s <= timestamp_s <= seg.end_s:
            return seg.id
    closest = min(
        recipe.transcript.segments,
        key=lambda seg: abs(seg.start_s - timestamp_s),
    )
    return closest.id


def _next_uncertainty_index(recipe: Recipe) -> int:
    max_idx = 0
    for unc in recipe.uncertainties:
        match = _UNC_ID_RE.match(unc.id)
        if match:
            max_idx = max(max_idx, int(match.group(1)))
    return max_idx + 1


def _find_matching_frame_t_s(
    candidate_t_s: float,
    analyzed_frames: list[Frame],
) -> float:
    for frame in analyzed_frames:
        if abs(frame.t_s - candidate_t_s) < 1e-3:
            return frame.t_s
    raise ValueError(
        f"Mismatch frame_t_s={candidate_t_s} does not match any provided frame "
        f"(valid: {[f.t_s for f in analyzed_frames]})."
    )


def _build_recipe_context_text(
    recipe: Recipe,
    analyzed_items: list[tuple[int, Frame]],
) -> str:
    ing_lines = []
    for ing in recipe.ingredients:
        qty = ing.quantity
        qty_str = (
            f"{_format_num(qty.value)} {qty.unit.value} ({qty.qualifier.value})"
            if qty.value is not None
            else f"{qty.vague_text or qty.unit.value} ({qty.qualifier.value})"
        )
        ing_lines.append(
            f"- {ing.id}: {ing.name.en} ({ing.name.hi or ''}) | "
            f"spoken={qty_str} | timestamp_s={ing.timestamp_s}"
        )

    step_lines = [
        f"- {step.id} (order {step.order}, stage={step.stage.value}, "
        f"{step.start_s}-{step.end_s}s): {step.text.en}"
        for step in recipe.steps
    ]

    frame_lines = [
        f"- frame_index={idx} | t_s={frame.t_s} | s3_key={frame.s3_key}"
        for idx, frame in analyzed_items
    ]

    return (
        "Inspect the attached recipe video frames and compare them against the "
        "spoken recipe below.\n"
        "Return one FrameObservation per frame_index with exact Stage enum values, "
        "observed_ingredients, and hedged estimated_quantities ONLY when clearly visible.\n"
        "Flag audio_video_mismatch ONLY when (a) a numeric exact/approx spoken quantity "
        "differs from the visual estimate by strictly > 25%, or (b) a clearly different "
        "ingredient is shown. Always use hedged wording and populate Devanagari Hindi.\n\n"
        f"## Recipe: {recipe.title.en}\n"
        "### Ingredients\n"
        + ("\n".join(ing_lines) if ing_lines else "- (none)")
        + "\n\n### Steps\n"
        + ("\n".join(step_lines) if step_lines else "- (none)")
        + "\n\n### Attached Frames (in order)\n"
        + "\n".join(frame_lines)
    )


def _build_content_blocks(
    prompt_text: str,
    analyzed_frames: list[tuple[int, Frame, bytes]],
) -> list[ContentBlock]:
    blocks: list[ContentBlock] = [{"text": prompt_text}]
    for idx, frame, img_bytes in analyzed_frames:
        img_format = _detect_image_format(img_bytes, hint=frame.s3_key)
        blocks.append({"text": f"Frame frame_index={idx} t_s={frame.t_s} s3_key={frame.s3_key}:"})
        blocks.append({"image": {"format": img_format, "source": {"bytes": img_bytes}}})
    return blocks


def _invoke_vision_agent(
    model: BedrockModel,
    system_prompt: str,
    content_blocks: list[ContentBlock],
) -> VisionAgentOutput:
    agent = Agent(
        model=model,
        system_prompt=system_prompt,
        structured_output_model=VisionAgentOutput,
        callback_handler=None,
    )
    result = agent(content_blocks)
    output = result.structured_output
    if output is None:
        raise ValueError("VisionVerifierAgent returned empty structured_output.")
    if isinstance(output, VisionAgentOutput):
        return output
    return VisionAgentOutput.model_validate(output)


def _normalize_vision_output(
    output: VisionAgentOutput,
    recipe: Recipe,
    all_frames: list[Frame],
    analyzed_indices: list[int],
) -> VisionVerificationResult:
    """Validate model output, enforce >25% threshold, and emit schema-exact objects."""
    ingredient_map = {ing.id: ing for ing in recipe.ingredients}
    analyzed_index_set = set(analyzed_indices)
    analyzed_frames = [all_frames[i] for i in analyzed_indices]

    # 1. Map FrameObservations back onto input Frame entries without drifting t_s/s3_key.
    obs_by_index: dict[int, FrameObservation] = {}
    for obs in output.frame_observations:
        if obs.frame_index in analyzed_index_set:
            obs_by_index[obs.frame_index] = obs
        else:
            # Fallback match by timestamp if index is off.
            for idx in analyzed_indices:
                if abs(all_frames[idx].t_s - obs.t_s) < 1e-3:
                    obs_by_index[idx] = obs
                    break

    result_frames: list[Frame] = []
    for idx, frame in enumerate(all_frames):
        obs = obs_by_index.get(idx)
        if obs is None:
            result_frames.append(
                frame.model_copy(
                    update={
                        "stage": frame.stage or Stage.other,
                        "observed_ingredients": [],
                        "estimated_quantities": [],
                    }
                )
            )
            continue

        estimates: list[EstimatedQuantity] = []
        for est in obs.estimated_quantities:
            if est.ingredient_id not in ingredient_map:
                continue
            hedged_text = _ensure_hedged_estimate(est.text)
            if hedged_text:
                estimates.append(
                    EstimatedQuantity(ingredient_id=est.ingredient_id, text=hedged_text)
                )

        result_frames.append(
            frame.model_copy(
                update={
                    "stage": obs.stage,
                    "observed_ingredients": [
                        item.strip() for item in obs.observed_ingredients if item.strip()
                    ],
                    "estimated_quantities": estimates,
                }
            )
        )

    # 2. Validate mismatch candidates, enforce >25% rule & deduplicate by ingredient_id.
    best_by_ingredient: dict[str, tuple[float, VisualMismatchCandidate, float]] = {}
    for candidate in output.mismatches:
        ing = ingredient_map.get(candidate.ingredient_id)
        if ing is None:
            raise ValueError(
                f"Mismatch ingredient_id '{candidate.ingredient_id}' not found in recipe "
                f"(valid: {sorted(ingredient_map)})."
            )

        matched_t_s = _find_matching_frame_t_s(candidate.frame_t_s, analyzed_frames)

        if not candidate.question.en or not candidate.question.en.strip():
            raise ValueError(
                f"Mismatch question.en is empty for '{candidate.ingredient_id}'."
            )
        if not candidate.question.hi or not candidate.question.hi.strip():
            raise ValueError(
                f"Mismatch question.hi (Devanagari) is missing for '{candidate.ingredient_id}'."
            )
        if not _is_hedged(candidate.question.en):
            raise ValueError(
                f"Mismatch question.en for '{candidate.ingredient_id}' must use hedged "
                "wording (e.g. 'appears to', 'seems to', 'about')."
            )

        score = 1.0  # default ranking score for clear different-ingredient mismatches
        if candidate.mismatch_reason == "quantity":
            qty = ing.quantity
            # Only compare against numeric exact/approx spoken quantities.
            if qty.qualifier not in (Qualifier.exact, Qualifier.approx) or qty.value is None:
                logger.info(
                    "vision_mismatch_skipped reason=non_numeric_spoken ingredient_id=%s",
                    ing.id,
                )
                continue
            if candidate.video_value is None or candidate.video_unit is None:
                logger.info(
                    "vision_mismatch_skipped reason=missing_video_estimate ingredient_id=%s",
                    ing.id,
                )
                continue

            rel_diff = _relative_difference(
                qty.value, qty.unit, candidate.video_value, candidate.video_unit
            )
            if rel_diff is None:
                logger.info(
                    "vision_mismatch_skipped reason=incompatible_units ingredient_id=%s "
                    "audio_unit=%s video_unit=%s",
                    ing.id,
                    qty.unit.value,
                    candidate.video_unit.value,
                )
                continue
            if rel_diff <= MISMATCH_THRESHOLD + 1e-9:
                logger.info(
                    "vision_mismatch_skipped reason=within_threshold ingredient_id=%s diff=%.3f",
                    ing.id,
                    rel_diff,
                )
                continue
            score = rel_diff

        existing = best_by_ingredient.get(ing.id)
        if existing is None or score > existing[0]:
            best_by_ingredient[ing.id] = (score, candidate, matched_t_s)

    # 3. Build schema-exact Uncertainty objects with 3 options: audio / video / custom.
    next_idx = _next_uncertainty_index(recipe)
    uncertainties: list[Uncertainty] = []
    for ing_id in sorted(best_by_ingredient):
        _, candidate, matched_t_s = best_by_ingredient[ing_id]
        ing = ingredient_map[ing_id]
        qty = ing.quantity

        audio_val = (
            QuantityValue(value=qty.value, unit=qty.unit)
            if qty.value is not None
            else None
        )
        video_val = (
            QuantityValue(value=candidate.video_value, unit=candidate.video_unit)
            if candidate.video_value is not None and candidate.video_unit is not None
            else None
        )

        audio_label = (
            candidate.audio_label
            if candidate.audio_label and candidate.audio_label.en and candidate.audio_label.hi
            else _default_audio_label(ing)
        )
        video_label = (
            candidate.video_label
            if candidate.video_label and candidate.video_label.en and candidate.video_label.hi
            else _default_video_label(candidate.video_value, candidate.video_unit, ing)
        )
        custom_label = (
            candidate.custom_label
            if candidate.custom_label and candidate.custom_label.en and candidate.custom_label.hi
            else _default_custom_label()
        )

        evidence_ts = ing.timestamp_s
        seg_id = _match_segment_id(recipe, evidence_ts)
        if evidence_ts is None and seg_id and recipe.transcript is not None:
            for seg in recipe.transcript.segments:
                if seg.id == seg_id:
                    evidence_ts = seg.start_s
                    break

        uncertainties.append(
            Uncertainty(
                id=f"unc_{next_idx}",
                type=UncertaintyType.audio_video_mismatch,
                state=UncertaintyState.open,
                target=UncertaintyTarget(kind="ingredient", id=ing.id),
                question=LocalizedText(
                    en=candidate.question.en.strip(),
                    hi=candidate.question.hi.strip(),
                ),
                options=[
                    UncertaintyOption(
                        id="opt_1",
                        label=audio_label,
                        value=audio_val,
                        source=QuantitySource.audio,
                    ),
                    UncertaintyOption(
                        id="opt_2",
                        label=video_label,
                        value=video_val,
                        source=QuantitySource.video,
                    ),
                    UncertaintyOption(
                        id="opt_3",
                        label=custom_label,
                        value=None,
                        source=QuantitySource.user,
                    ),
                ],
                evidence=UncertaintyEvidence(
                    segment_id=seg_id,
                    timestamp_s=evidence_ts,
                    frame_t_s=matched_t_s,
                ),
                resolution=None,
            )
        )
        next_idx += 1

    return VisionVerificationResult(frames=result_frames, uncertainties=uncertainties)


# ---------------------------------------------------------------------------
# Public entry point
# ---------------------------------------------------------------------------


def verify_video_frames(
    recipe: Recipe,
    frames: Sequence[dict[str, Any] | Frame],
    image_bytes_by_key: dict[str, bytes] | None = None,
    *,
    image_paths_by_key: dict[str, str | Path] | None = None,
    frame_count_limit: int | None = None,
) -> VisionVerificationResult:
    """Analyze up to 8 stage-aligned video frames against a canonical `Recipe`.

    - Reuses shared `get_bedrock_model()` (`temperature=0.2` <= 0.3).
    - Wraps Bedrock invocation in a 45 s timeout with 1 retry on failure/validation error.
    - Returns a safe fallback (`frames` with empty observations, `uncertainties=[]`)
      instead of crashing if image bytes are missing or Bedrock fails.
    """
    started_total = time.perf_counter()
    limit = _resolve_frame_limit(frame_count_limit)
    normalized_inputs = _normalize_input_frames(frames, limit)
    all_frames = [item[0] for item in normalized_inputs]

    if not all_frames:
        logger.info("vision_verify_skipped reason=no_frames input_frames=0")
        return VisionVerificationResult(frames=[], uncertainties=[])

    analyzed_items: list[tuple[int, Frame, bytes]] = []
    for idx, (frame, extras) in enumerate(normalized_inputs):
        raw_bytes = _resolve_frame_bytes(frame, extras, image_bytes_by_key, image_paths_by_key)
        if raw_bytes:
            analyzed_items.append((idx, frame, raw_bytes))
        else:
            logger.warning("vision_frame_bytes_missing frame_index=%d s3_key=%s", idx, frame.s3_key)

    if not analyzed_items:
        logger.warning(
            "vision_verify_fallback reason=no_image_bytes input_frames=%d latency_ms=%d",
            len(all_frames),
            int((time.perf_counter() - started_total) * 1000),
        )
        return VisionVerificationResult(
            frames=[
                f.model_copy(
                    update={
                        "stage": f.stage or Stage.other,
                        "observed_ingredients": [],
                        "estimated_quantities": [],
                    }
                )
                for f in all_frames
            ],
            uncertainties=[],
        )

    system_prompt = _load_system_prompt()
    base_prompt_text = _build_recipe_context_text(
        recipe, [(idx, frame) for idx, frame, _ in analyzed_items]
    )
    analyzed_indices = [idx for idx, _, _ in analyzed_items]

    try:
        model = get_bedrock_model()
    except Exception as exc:  # noqa: BLE001 — safe fallback, never crash pipeline
        logger.error(
            "vision_verify_fallback stage=model_init error_type=%s input_frames=%d latency_ms=%d",
            type(exc).__name__,
            len(all_frames),
            int((time.perf_counter() - started_total) * 1000),
        )
        return VisionVerificationResult(
            frames=[
                f.model_copy(
                    update={
                        "stage": f.stage or Stage.other,
                        "observed_ingredients": [],
                        "estimated_quantities": [],
                    }
                )
                for f in all_frames
            ],
            uncertainties=[],
        )

    prompt_text = base_prompt_text
    last_error: Exception | None = None

    for attempt in range(1, _MAX_ATTEMPTS + 1):
        started = time.perf_counter()
        try:
            content_blocks = _build_content_blocks(prompt_text, analyzed_items)
            with ThreadPoolExecutor(max_workers=1) as executor:
                future = executor.submit(
                    _invoke_vision_agent, model, system_prompt, content_blocks
                )
                raw_output = future.result(timeout=_AGENT_TIMEOUT_S)

            verified = _normalize_vision_output(
                raw_output, recipe, all_frames, analyzed_indices
            )
            latency_ms = int((time.perf_counter() - started) * 1000)
            observed_count = sum(len(f.observed_ingredients) for f in verified.frames)
            estimated_count = sum(len(f.estimated_quantities) for f in verified.frames)
            logger.info(
                "vision_verify_complete attempt=%d input_frames=%d analyzed_frames=%d "
                "observed=%d estimated=%d mismatches=%d latency_ms=%d",
                attempt,
                len(all_frames),
                len(analyzed_items),
                observed_count,
                estimated_count,
                len(verified.uncertainties),
                latency_ms,
            )
            return verified

        except (FuturesTimeoutError, ValidationError, ValueError) as exc:
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "vision_verify_attempt_failed attempt=%d error_type=%s "
                "input_frames=%d latency_ms=%d",
                attempt,
                type(exc).__name__,
                len(all_frames),
                latency_ms,
            )
            if attempt < _MAX_ATTEMPTS:
                prompt_text = (
                    f"{base_prompt_text}\n\n"
                    "The previous attempt failed validation with the following error. "
                    f"Fix it and return a valid VisionAgentOutput:\n{exc}"
                )
        except Exception as exc:  # noqa: BLE001 — safe fallback on Bedrock/runtime errors
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "vision_verify_attempt_error attempt=%d error_type=%s "
                "input_frames=%d latency_ms=%d",
                attempt,
                type(exc).__name__,
                len(all_frames),
                latency_ms,
            )

    logger.error(
        "vision_verify_fallback reason=attempts_exhausted error_type=%s "
        "input_frames=%d total_latency_ms=%d",
        type(last_error).__name__ if last_error else "UnknownError",
        len(all_frames),
        int((time.perf_counter() - started_total) * 1000),
    )
    return VisionVerificationResult(
        frames=[
            f.model_copy(
                update={
                    "stage": f.stage or Stage.other,
                    "observed_ingredients": [],
                    "estimated_quantities": [],
                }
            )
            for f in all_frames
        ],
        uncertainties=[],
    )
