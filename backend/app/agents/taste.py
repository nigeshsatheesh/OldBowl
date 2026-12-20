"""TasteAgent implementation using Strands Agents SDK + Amazon Bedrock.

Task: T-29 (Old Bowl — FR-14).

Returns a schema-exact ``CustomiseResult`` with concrete ``from -> to``
suggestions grounded strictly in the original recipe's actual quantities.
"""

from __future__ import annotations

import logging
from typing import Any, Callable

from strands import Agent

from .config import AgentSettings, build_bedrock_model, load_agent_settings
from .contracts import (
    CustomiseChange,
    CustomiseResult,
    LanguageCode,
    LocalizedText,
    Quantity,
    Recipe,
    UserPreferences,
)
from .runtime import load_prompt, run_structured_with_reliability
from .tools import (
    ScalerFn,
    TasteFn,
    _fallback_scale_recipe,
    _normalize_scale_result,
    _try_import_teammate_scaler,
)

logger = logging.getLogger("oldbowl.agents")

AgentFactory = Callable[..., Any]


def _resolve_baseline_quantities(
    recipe: Recipe,
    servings: int | None,
    scaler_fn: ScalerFn | None,
) -> tuple[int, dict[str, Quantity]]:
    """Return effective servings and baseline per-ingredient quantities.

    Never mutates ``recipe`` and never multiplies ``vague``/``missing`` items.
    """
    if servings is None or servings == recipe.base_servings:
        return recipe.base_servings, {
            ing.id: ing.quantity.model_copy(deep=True) for ing in recipe.ingredients
        }

    scaler = scaler_fn or _try_import_teammate_scaler()
    if scaler is not None:
        raw = scaler(recipe, servings)
        scaled = _normalize_scale_result(raw, recipe, servings)
    else:
        scaled = _fallback_scale_recipe(recipe, servings)

    qty_map: dict[str, Quantity] = {
        ing.id: ing.quantity.model_copy(deep=True) for ing in recipe.ingredients
    }
    for item in scaled.ingredients:
        qty_map[item.id] = item.quantity.model_copy(deep=True)
    return servings, qty_map


def _build_taste_prompt(
    *,
    recipe: Recipe,
    preferences_text: str,
    user_preferences: UserPreferences | None,
    effective_servings: int,
    baseline_quantities: dict[str, Quantity],
    language: LanguageCode,
    validation_hint: str | None = None,
) -> str:
    """Build grounded prompt listing exact baseline recipe quantities."""
    ing_lines = []
    for ing in recipe.ingredients:
        qty = baseline_quantities.get(ing.id, ing.quantity)
        val_repr = str(qty.value) if qty.value is not None else "null"
        vague_note = f", vague_text={qty.vague_text!r}" if qty.vague_text else ""
        ing_lines.append(
            f"- id={ing.id} | name={ing.name.en or ing.id} "
            f"| from={{value: {val_repr}, unit: {qty.unit.value!r}}} "
            f"| qualifier={qty.qualifier.value}{vague_note}"
        )

    step_lines = [
        f"- Step {s.order} ({s.id}): {s.text.en or ''}"
        + (f" [cue: {s.cue.en}]" if s.cue and s.cue.en else "")
        for s in sorted(recipe.steps, key=lambda x: x.order)
    ]

    pref_parts = []
    if user_preferences is not None:
        if user_preferences.sweetness:
            pref_parts.append(f"sweetness={user_preferences.sweetness}")
        if user_preferences.spice:
            pref_parts.append(f"spice={user_preferences.spice}")
        if user_preferences.avoid:
            pref_parts.append(f"avoid={user_preferences.avoid}")
    saved_prefs_str = ", ".join(pref_parts) if pref_parts else "None saved"

    sections = [
        f"Recipe: {recipe.title.en or recipe.id} (id: {recipe.id})",
        f"Servings basis: {effective_servings} "
        f"(base_servings={recipe.base_servings}, assumed={recipe.base_servings_assumed})",
        f"Requested language: {language} (populate both en and hi in Devanagari)",
        f"Requested taste adjustment: {preferences_text}",
        f"Saved user preferences: {saved_prefs_str}",
        "Ingredients (use these EXACT values for `from`):\n"
        + ("\n".join(ing_lines) if ing_lines else "- None"),
        "Steps:\n" + ("\n".join(step_lines) if step_lines else "- None"),
        "Return a CustomiseResult with apply_hint='PATCH /recipes/{id}'.",
    ]
    if validation_hint:
        sections.append(validation_hint)
    return "\n\n".join(sections)


def _ground_customise_result(
    raw: CustomiseResult,
    recipe: Recipe,
    baseline_quantities: dict[str, Quantity],
) -> CustomiseResult:
    """Enforce original-recipe grounding on LLM-produced ``CustomiseResult``.

    - Drops non-``add`` changes whose ``ingredient_id`` is not in the recipe.
    - Overwrites ``from`` on existing ingredients with the real baseline quantity
      so original measurements can never be hallucinated.
    - Normalizes ``remove`` (``to=None``), ``add`` (``from=None``), and
      ``apply_hint``.
    """
    valid_ids = {ing.id for ing in recipe.ingredients}
    grounded_changes: list[CustomiseChange] = []

    for change in raw.changes:
        if change.change != "add" and change.ingredient_id not in valid_ids:
            logger.warning(
                "taste_agent_dropped_unknown_ingredient",
                extra={
                    "recipe_id": recipe.id,
                    "ingredient_id": change.ingredient_id,
                    "change": change.change,
                },
            )
            continue

        reason = change.reason
        if not reason.en and reason.hi:
            reason = reason.model_copy(update={"en": reason.hi})

        if change.change == "add":
            from_qty = None
            to_qty = change.to_quantity
        else:
            actual = baseline_quantities[change.ingredient_id]
            from_qty = {"value": actual.value, "unit": actual.unit.value}
            to_qty = None if change.change == "remove" else change.to_quantity

        grounded_changes.append(
            CustomiseChange(
                ingredient_id=change.ingredient_id,
                change=change.change,
                from_quantity=from_qty,
                to_quantity=to_qty,
                reason=reason,
            )
        )

    summary = raw.summary
    if not summary.en and summary.hi:
        summary = summary.model_copy(update={"en": summary.hi})

    return CustomiseResult(
        summary=summary,
        changes=grounded_changes,
        apply_hint="PATCH /recipes/{id}",
    )


def _safe_taste_fallback(preferences_text: str) -> CustomiseResult:
    """Safe bilingual fallback when Bedrock fails or output stays invalid."""
    return CustomiseResult(
        summary=LocalizedText(
            en=(
                f"Sorry, I couldn't prepare taste suggestions for "
                f"'{preferences_text}' right now. The original recipe was not changed."
            ),
            hi=(
                f"माफ़ कीजिए, अभी '{preferences_text}' के लिए स्वाद सुझाव तैयार "
                "नहीं हो सके। मूल रेसिपी में कोई बदलाव नहीं किया गया है।"
            ),
        ),
        changes=[],
        apply_hint="PATCH /recipes/{id}",
    )


class TasteAgent:
    """Generates taste-based ingredient adjustments as ``CustomiseResult``."""

    def __init__(
        self,
        *,
        model: Any = None,
        settings: AgentSettings | None = None,
        scaler_fn: ScalerFn | None = None,
        agent_factory: AgentFactory | None = None,
        system_prompt: str | None = None,
    ) -> None:
        self.settings = settings or load_agent_settings()
        self._model = model
        self._scaler_fn = scaler_fn
        self._agent_factory = agent_factory or Agent
        self._system_prompt = system_prompt or load_prompt("taste_customise.md")

    def _resolve_model(self) -> Any:
        if self._model is not None:
            return self._model
        self._model = build_bedrock_model(self.settings)
        return self._model

    def customise(
        self,
        recipe: Recipe,
        preferences_text: str | None = None,
        *,
        servings: int | None = None,
        user_preferences: UserPreferences | None = None,
        language: LanguageCode | None = None,
    ) -> CustomiseResult:
        """Suggest concrete ``from -> to`` ingredient edits for taste preferences.

        Does not mutate ``recipe``.
        """
        effective_lang: LanguageCode = language or recipe.display_language or "en"
        effective_text = (preferences_text or "").strip() or (
            user_preferences.taste_text.strip()
            if user_preferences and user_preferences.taste_text
            else ""
        )
        if not effective_text:
            return CustomiseResult(
                summary=LocalizedText(
                    en=(
                        "No taste preference was provided or saved yet. "
                        "Original recipe quantities remain unchanged."
                    ),
                    hi=(
                        "अभी कोई स्वाद पसंद नहीं दी गई है या सहेजी गई है। "
                        "मूल रेसिपी की मात्राएँ वैसी ही रखी गई हैं।"
                    ),
                ),
                changes=[],
                apply_hint="PATCH /recipes/{id}",
            )

        if servings is not None and servings < 1:
            return CustomiseResult(
                summary=LocalizedText(
                    en="Servings must be at least 1 to compute taste adjustments.",
                    hi="स्वाद सुझाव के लिए कम से कम 1 सर्विंग चुनें।",
                ),
                changes=[],
                apply_hint="PATCH /recipes/{id}",
            )

        try:
            model = self._resolve_model()
        except Exception:
            return _safe_taste_fallback(effective_text)

        effective_servings, baseline_quantities = _resolve_baseline_quantities(
            recipe, servings, self._scaler_fn
        )

        def _invoke(validation_hint: str | None) -> CustomiseResult:
            agent = self._agent_factory(
                model=model,
                system_prompt=self._system_prompt,
                callback_handler=None,
            )
            prompt = _build_taste_prompt(
                recipe=recipe,
                preferences_text=effective_text,
                user_preferences=user_preferences,
                effective_servings=effective_servings,
                baseline_quantities=baseline_quantities,
                language=effective_lang,
                validation_hint=validation_hint,
            )
            return agent.structured_output(CustomiseResult, prompt)

        result, used_fallback = run_structured_with_reliability(
            stage="taste_customise",
            input_summary_obj={
                "recipe_id": recipe.id,
                "preferences_len": len(effective_text),
                "servings": effective_servings,
                "ingredient_count": len(recipe.ingredients),
            },
            invoke_once=_invoke,
            output_model=CustomiseResult,
            fallback_factory=lambda _exc: _safe_taste_fallback(effective_text),
            timeout_s=self.settings.timeout_s,
            max_retries=self.settings.max_retries,
            recipe_id=recipe.id,
        )
        if used_fallback:
            return result
        return _ground_customise_result(result, recipe, baseline_quantities)

    def as_delegate(self) -> TasteFn:
        """Return a ``TasteFn`` callable compatible with ``CookingChatAgent``."""

        def _delegate(
            recipe: Recipe,
            preferences_text: str,
            user_preferences: UserPreferences | None,
            language: LanguageCode,
        ) -> CustomiseResult:
            return self.customise(
                recipe,
                preferences_text,
                user_preferences=user_preferences,
                language=language,
            )

        return _delegate
