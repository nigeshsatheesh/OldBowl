"""SubstitutionAgent implementation using Strands Agents SDK + Amazon Bedrock.

Task: T-29 (Old Bowl — FR-15).

Returns a schema-exact ``SubstitutionResult`` where every option is explicitly
marked as ``source="agent_suggestion"`` and never claims to be an exact
measurement from the original recipe.
"""

from __future__ import annotations

from typing import Any, Callable

from strands import Agent

from .config import AgentSettings, build_bedrock_model, load_agent_settings
from .contracts import (
    Ingredient,
    LanguageCode,
    Qualifier,
    Quantity,
    QuantitySource,
    Recipe,
    SubstitutionOption,
    SubstitutionResult,
    UserPreferences,
)
from .runtime import load_prompt, run_structured_with_reliability
from .tools import SubstitutionFn, _find_ingredient

AgentFactory = Callable[..., Any]


def _build_substitution_prompt(
    *,
    recipe: Recipe,
    ingredient: Ingredient,
    reason: str,
    user_preferences: UserPreferences | None,
    language: LanguageCode,
    validation_hint: str | None = None,
) -> str:
    """Build grounded prompt with the target ingredient's exact recipe data."""
    qty = ingredient.quantity
    val_repr = str(qty.value) if qty.value is not None else "null"
    vague_note = f", vague_text={qty.vague_text!r}" if qty.vague_text else ""

    used_in_steps = [
        f"Step {s.order} ({s.id}): {s.text.en or ''}"
        for s in sorted(recipe.steps, key=lambda x: x.order)
        if ingredient.id in s.ingredient_ids
    ]
    avoid_list = (
        user_preferences.avoid if user_preferences and user_preferences.avoid else []
    )

    sections = [
        f"Recipe: {recipe.title.en or recipe.id} (id: {recipe.id})",
        f"Target ingredient: id={ingredient.id}, name_en={ingredient.name.en or ''}, "
        f"name_hi={ingredient.name.hi or ''}",
        f"Original quantity: value={val_repr}, unit={qty.unit.value}, "
        f"qualifier={qty.qualifier.value}{vague_note}",
        f"Substitution reason: {reason.strip() or 'Not available at home'}",
        f"Avoid list (do NOT suggest): {avoid_list if avoid_list else 'None'}",
        f"Requested language: {language} (populate both en and hi in Devanagari)",
        "Steps using this ingredient:\n"
        + ("\n".join(f"- {line}" for line in used_in_steps) if used_in_steps else "- Not linked to a specific step"),
        f"Return SubstitutionResult with ingredient_id={ingredient.id!r} and 2-4 options.",
    ]
    if validation_hint:
        sections.append(validation_hint)
    return "\n\n".join(sections)


def _ground_substitution_result(
    raw: SubstitutionResult,
    ingredient: Ingredient,
) -> SubstitutionResult:
    """Ensure substitutions are always labeled as approximate suggestions."""
    grounded_options: list[SubstitutionOption] = []
    for opt in raw.options:
        qty = opt.quantity
        if qty.value is None:
            qualifier = Qualifier.vague
        elif qty.qualifier == Qualifier.exact:
            qualifier = Qualifier.approx
        else:
            qualifier = qty.qualifier

        name = opt.name
        if not name.en and name.hi:
            name = name.model_copy(update={"en": name.hi})
        impact = opt.impact
        if not impact.en and impact.hi:
            impact = impact.model_copy(update={"en": impact.hi})

        grounded_options.append(
            SubstitutionOption(
                name=name,
                quantity=Quantity(
                    value=qty.value,
                    unit=qty.unit,
                    qualifier=qualifier,
                    source=QuantitySource.agent_suggestion,
                    vague_text=qty.vague_text,
                ),
                impact=impact,
            )
        )

    return SubstitutionResult(
        ingredient_id=ingredient.id,
        options=grounded_options,
    )


def _safe_substitution_fallback(ingredient_id: str) -> SubstitutionResult:
    """Safe empty fallback when Bedrock fails or output stays invalid."""
    return SubstitutionResult(ingredient_id=ingredient_id, options=[])


class SubstitutionAgent:
    """Suggests concrete ingredient substitutions as ``SubstitutionResult``."""

    def __init__(
        self,
        *,
        model: Any = None,
        settings: AgentSettings | None = None,
        agent_factory: AgentFactory | None = None,
        system_prompt: str | None = None,
    ) -> None:
        self.settings = settings or load_agent_settings()
        self._model = model
        self._agent_factory = agent_factory or Agent
        self._system_prompt = system_prompt or load_prompt("substitution.md")

    def _resolve_model(self) -> Any:
        if self._model is not None:
            return self._model
        self._model = build_bedrock_model(self.settings)
        return self._model

    def suggest(
        self,
        recipe: Recipe,
        ingredient_id: str,
        *,
        reason: str = "",
        user_preferences: UserPreferences | None = None,
        language: LanguageCode | None = None,
    ) -> SubstitutionResult:
        """Suggest 2–4 substitutions for an ingredient in ``recipe``.

        Accepts either exact ``ingredient.id`` or ingredient name. Returns an
        empty ``SubstitutionResult`` if the ingredient is not in ``recipe``.
        """
        effective_lang: LanguageCode = language or recipe.display_language or "en"
        ingredient = _find_ingredient(recipe, ingredient_id)
        if ingredient is None:
            return SubstitutionResult(ingredient_id=ingredient_id, options=[])

        try:
            model = self._resolve_model()
        except Exception:
            return _safe_substitution_fallback(ingredient.id)

        def _invoke(validation_hint: str | None) -> SubstitutionResult:
            agent = self._agent_factory(
                model=model,
                system_prompt=self._system_prompt,
                callback_handler=None,
            )
            prompt = _build_substitution_prompt(
                recipe=recipe,
                ingredient=ingredient,
                reason=reason,
                user_preferences=user_preferences,
                language=effective_lang,
                validation_hint=validation_hint,
            )
            return agent.structured_output(SubstitutionResult, prompt)

        result, used_fallback = run_structured_with_reliability(
            stage="substitution",
            input_summary_obj={
                "recipe_id": recipe.id,
                "ingredient_id": ingredient.id,
                "reason_len": len(reason),
            },
            invoke_once=_invoke,
            output_model=SubstitutionResult,
            fallback_factory=lambda _exc: _safe_substitution_fallback(ingredient.id),
            timeout_s=self.settings.timeout_s,
            max_retries=self.settings.max_retries,
            recipe_id=recipe.id,
        )
        if used_fallback:
            return result
        return _ground_substitution_result(result, ingredient)

    def as_delegate(self) -> SubstitutionFn:
        """Return a ``SubstitutionFn`` callable compatible with ``CookingChatAgent``."""

        def _delegate(
            recipe: Recipe,
            ingredient: Ingredient,
            reason: str,
            language: LanguageCode,
        ) -> SubstitutionResult:
            return self.suggest(
                recipe,
                ingredient.id,
                reason=reason,
                language=language,
            )

        return _delegate
