"""TranslatorAgent (T-24): populates Hindi (Devanagari) fields on a Recipe."""

from __future__ import annotations

import json
import logging
import time
from concurrent.futures import ThreadPoolExecutor, TimeoutError as FuturesTimeoutError
from pathlib import Path

from pydantic import BaseModel, Field, ValidationError
from strands import Agent
from strands.models import BedrockModel

from app.models.recipe import LocalizedText, Recipe

from .config import get_bedrock_model

logger = logging.getLogger(__name__)

_PROMPT_PATH = Path(__file__).resolve().parent / "prompts" / "translator.md"
_AGENT_TIMEOUT_S = 45.0
_MAX_ATTEMPTS = 2


class IngredientTranslation(BaseModel):
    id: str
    name_hi: str
    note_hi: str | None = None


class StepTranslation(BaseModel):
    id: str
    text_hi: str
    cue_hi: str | None = None


class OptionTranslation(BaseModel):
    id: str
    label_hi: str


class UncertaintyTranslation(BaseModel):
    id: str
    question_hi: str
    options: list[OptionTranslation] = Field(default_factory=list)


class SegmentTranslation(BaseModel):
    id: str
    hi: str


class HindiTranslationBundle(BaseModel):
    """Compact structured output holding only IDs and Devanagari Hindi strings."""

    title_hi: str
    summary_hi: str | None = None
    ingredients: list[IngredientTranslation] = Field(default_factory=list)
    steps: list[StepTranslation] = Field(default_factory=list)
    uncertainties: list[UncertaintyTranslation] = Field(default_factory=list)
    segments: list[SegmentTranslation] = Field(default_factory=list)


def _load_system_prompt() -> str:
    return _PROMPT_PATH.read_text(encoding="utf-8")


def _build_source_payload(recipe: Recipe) -> dict:
    """Extract only translatable text fields and IDs so metadata cannot drift."""
    segments = []
    if recipe.transcript is not None:
        for seg in recipe.transcript.segments:
            source_text = (
                seg.translations.en
                if seg.translations is not None and seg.translations.en
                else seg.text
            )
            segments.append({"id": seg.id, "text": source_text})

    return {
        "title_en": recipe.title.en,
        "summary_en": recipe.summary.en if recipe.summary is not None else None,
        "ingredients": [
            {
                "id": ing.id,
                "name_en": ing.name.en,
                "note_en": ing.note.en if ing.note is not None else None,
            }
            for ing in recipe.ingredients
        ],
        "steps": [
            {
                "id": step.id,
                "text_en": step.text.en,
                "cue_en": step.cue.en if step.cue is not None else None,
            }
            for step in recipe.steps
        ],
        "uncertainties": [
            {
                "id": unc.id,
                "question_en": unc.question.en,
                "options": [
                    {"id": opt.id, "label_en": opt.label.en} for opt in unc.options
                ],
            }
            for unc in recipe.uncertainties
        ],
        "segments": segments,
    }


def _apply_translations(recipe: Recipe, bundle: HindiTranslationBundle) -> Recipe:
    """Validate translation completeness and apply `.hi` values onto a copy."""
    if not bundle.title_hi or not bundle.title_hi.strip():
        raise ValueError("Missing non-empty title_hi.")

    updated = recipe.model_copy(deep=True)
    updated.title = updated.title.model_copy(update={"hi": bundle.title_hi.strip()})

    if updated.summary is not None:
        if not bundle.summary_hi or not bundle.summary_hi.strip():
            raise ValueError("Missing non-empty summary_hi for combined recipe.")
        updated.summary = updated.summary.model_copy(
            update={"hi": bundle.summary_hi.strip()}
        )

    ing_map = {item.id: item for item in bundle.ingredients}
    for ing in updated.ingredients:
        tr = ing_map.get(ing.id)
        if tr is None or not tr.name_hi or not tr.name_hi.strip():
            raise ValueError(f"Missing name_hi for ingredient '{ing.id}'.")
        ing.name = ing.name.model_copy(update={"hi": tr.name_hi.strip()})
        if ing.note is not None:
            if not tr.note_hi or not tr.note_hi.strip():
                raise ValueError(f"Missing note_hi for ingredient '{ing.id}'.")
            ing.note = ing.note.model_copy(update={"hi": tr.note_hi.strip()})

    step_map = {item.id: item for item in bundle.steps}
    for step in updated.steps:
        tr = step_map.get(step.id)
        if tr is None or not tr.text_hi or not tr.text_hi.strip():
            raise ValueError(f"Missing text_hi for step '{step.id}'.")
        step.text = step.text.model_copy(update={"hi": tr.text_hi.strip()})
        if step.cue is not None:
            if not tr.cue_hi or not tr.cue_hi.strip():
                raise ValueError(f"Missing cue_hi for step '{step.id}'.")
            step.cue = step.cue.model_copy(update={"hi": tr.cue_hi.strip()})

    unc_map = {item.id: item for item in bundle.uncertainties}
    for unc in updated.uncertainties:
        tr = unc_map.get(unc.id)
        if tr is None or not tr.question_hi or not tr.question_hi.strip():
            raise ValueError(f"Missing question_hi for uncertainty '{unc.id}'.")
        unc.question = unc.question.model_copy(update={"hi": tr.question_hi.strip()})

        opt_map = {opt.id: opt for opt in tr.options}
        for opt in unc.options:
            opt_tr = opt_map.get(opt.id)
            if opt_tr is None or not opt_tr.label_hi or not opt_tr.label_hi.strip():
                raise ValueError(
                    f"Missing label_hi for uncertainty '{unc.id}' option '{opt.id}'."
                )
            opt.label = opt.label.model_copy(update={"hi": opt_tr.label_hi.strip()})

    if updated.transcript is not None:
        seg_map = {item.id: item for item in bundle.segments}
        for seg in updated.transcript.segments:
            seg_tr = seg_map.get(seg.id)
            if seg_tr is None or not seg_tr.hi or not seg_tr.hi.strip():
                raise ValueError(f"Missing hi translation for segment '{seg.id}'.")
            if seg.translations is None:
                seg.translations = LocalizedText(en=seg.text, hi=seg_tr.hi.strip())
            else:
                seg.translations = seg.translations.model_copy(
                    update={"hi": seg_tr.hi.strip()}
                )

    return updated


def _invoke_translator_agent(
    model: BedrockModel,
    system_prompt: str,
    user_prompt: str,
) -> HindiTranslationBundle:
    agent = Agent(
        model=model,
        system_prompt=system_prompt,
        structured_output_model=HindiTranslationBundle,
        callback_handler=None,
    )
    result = agent(user_prompt)
    output = result.structured_output
    if output is None:
        raise ValueError("TranslatorAgent returned empty structured_output.")
    if isinstance(output, HindiTranslationBundle):
        return output
    return HindiTranslationBundle.model_validate(output)


def translate_recipe_to_hindi(recipe: Recipe) -> Recipe:
    """Translate every LocalizedText field and transcript segment to Hindi.

    Uses Strands `Agent` with `structured_output_model=HindiTranslationBundle`
    so IDs, numbers, timestamps, enums, and nulls cannot drift. Returns a deep
    copy of `recipe` with `.hi` populated in Devanagari script.
    """
    system_prompt = _load_system_prompt()
    payload_json = json.dumps(
        _build_source_payload(recipe), ensure_ascii=False, indent=2
    )
    base_prompt = (
        "Translate all non-null fields in the JSON payload below into natural, "
        "everyday Hindi in Devanagari script. Preserve every ID, number, fraction, "
        "and null exactly.\n\n"
        f"```json\n{payload_json}\n```"
    )

    model = get_bedrock_model()
    last_error: Exception | None = None
    prompt = base_prompt

    for attempt in range(1, _MAX_ATTEMPTS + 1):
        started = time.perf_counter()
        try:
            with ThreadPoolExecutor(max_workers=1) as executor:
                future = executor.submit(
                    _invoke_translator_agent, model, system_prompt, prompt
                )
                bundle = future.result(timeout=_AGENT_TIMEOUT_S)

            translated = _apply_translations(recipe, bundle)

            latency_ms = int((time.perf_counter() - started) * 1000)
            seg_count = (
                len(recipe.transcript.segments) if recipe.transcript is not None else 0
            )
            logger.info(
                "translation_complete attempt=%d input_chars=%d "
                "ingredients=%d steps=%d uncertainties=%d segments=%d latency_ms=%d",
                attempt,
                len(prompt),
                len(translated.ingredients),
                len(translated.steps),
                len(translated.uncertainties),
                seg_count,
                latency_ms,
            )
            return translated

        except (FuturesTimeoutError, ValidationError, ValueError) as exc:
            latency_ms = int((time.perf_counter() - started) * 1000)
            last_error = exc
            logger.warning(
                "translation_attempt_failed attempt=%d error_type=%s latency_ms=%d",
                attempt,
                type(exc).__name__,
                latency_ms,
            )
            if attempt < _MAX_ATTEMPTS:
                prompt = (
                    f"{base_prompt}\n\n"
                    "The previous attempt failed validation with the following error. "
                    f"Fix it and return a complete HindiTranslationBundle:\n{exc}"
                )

    raise RuntimeError(
        f"TranslatorAgent failed after {_MAX_ATTEMPTS} attempts: {last_error}"
    ) from last_error
