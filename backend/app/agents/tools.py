"""Strands ``@tool`` definitions for ``CookingChatAgent`` (T-28).

Implements the six required tools from ``technical-requirement.md §7``:
1. ``get_recipe``
2. ``scale_recipe``
3. ``get_step``
4. ``suggest_substitution``
5. ``apply_taste_preferences``
6. ``check_dish_photo``

Integration notes:
    - ``scale_recipe`` prefers an injected ``scaler_fn`` or teammate MP's
      ``app.lib.scaler.scale`` when merged; otherwise uses a clearly flagged
      deterministic fallback that never scales vague/missing quantities.
    - ``suggest_substitution`` and ``apply_taste_preferences`` prefer injected
      delegates (e.g., T-29 ``SubstitutionAgent`` and ``TasteAgent``). When no
      delegate is wired, they return ``status: "delegate_unavailable"`` with
      ``is_suggestion: True`` and ``original_recipe_modified: False`` so the
      chat agent never fabricates authoritative measurements.
    - ``check_dish_photo`` uses an injected ``photo_checker_fn`` or runs a
      multimodal Strands ``Agent`` with Amazon Bedrock when photo bytes are
      attached to the current chat turn.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from typing import Any, Callable, Literal

from strands import Agent, tool

from .config import DEFAULT_AGENT_TIMEOUT_S
from .contracts import (
    CustomiseResult,
    Ingredient,
    LanguageCode,
    LocalizedText,
    PhotoFeedback,
    Qualifier,
    Quantity,
    Recipe,
    ScaledIngredient,
    ScaleResult,
    Step,
    SubstitutionResult,
    Unit,
    UserPreferences,
)
from .runtime import load_prompt, run_structured_with_reliability

ImageFormat = Literal["png", "jpeg", "gif", "webp"]

ScalerFn = Callable[[Recipe, int], ScaleResult | dict[str, Any] | list[Any]]
SubstitutionFn = Callable[[Recipe, Ingredient, str, LanguageCode], SubstitutionResult]
TasteFn = Callable[[Recipe, str, UserPreferences | None, LanguageCode], CustomiseResult]
PhotoCheckerFn = Callable[
    [Recipe, Step, bytes, ImageFormat, LanguageCode], PhotoFeedback
]

_FRIENDLY_STEPS = (0.25, 1.0 / 3.0, 0.5, 2.0 / 3.0, 0.75, 1.0)
_STEP_NUMBER_RE = re.compile(r"^(?:step[_\s-]*)?(\d+)$", re.IGNORECASE)
_NON_SCALABLE_QUALIFIERS = {Qualifier.vague, Qualifier.missing}


@dataclass
class ChatToolContext:
    """Per-request context shared across the six CookingChatAgent tools."""

    recipe: Recipe
    language: LanguageCode = "en"
    session_id: str | None = None
    user_preferences: UserPreferences | None = None
    photo_bytes: bytes | None = None
    photo_format: ImageFormat = "jpeg"
    model: Any = None
    timeout_s: float = DEFAULT_AGENT_TIMEOUT_S
    max_retries: int = 1
    scaler_fn: ScalerFn | None = None
    substitution_fn: SubstitutionFn | None = None
    taste_fn: TasteFn | None = None
    photo_checker_fn: PhotoCheckerFn | None = None
    last_photo_feedback: PhotoFeedback | None = field(default=None, init=False)
    tools_called: list[str] = field(default_factory=list, init=False)

    def record_tool_call(self, name: str) -> None:
        self.tools_called.append(name)


def _find_step(recipe: Recipe, step_ref: str) -> Step | None:
    """Match a step by exact ID (``step_2``) or numeric order (``2`` / ``step 2``)."""
    raw = step_ref.strip()
    if not raw:
        return None
    for step in recipe.steps:
        if step.id.lower() == raw.lower():
            return step
    match = _STEP_NUMBER_RE.match(raw)
    if match:
        order = int(match.group(1))
        for step in recipe.steps:
            if step.order == order:
                return step
    return None


def _find_ingredient(recipe: Recipe, ingredient_ref: str) -> Ingredient | None:
    """Match an ingredient by exact ID or case-insensitive EN/HI/raw name."""
    raw = ingredient_ref.strip().lower()
    if not raw:
        return None
    for ing in recipe.ingredients:
        if ing.id.lower() == raw:
            return ing
    for ing in recipe.ingredients:
        candidates = [
            (ing.name.en or "").lower(),
            (ing.name.hi or "").lower(),
            (ing.raw_phrase or "").lower(),
        ]
        if any(raw == c or (raw and raw in c) for c in candidates if c):
            return ing
    return None


def _round_friendly(value: float) -> float:
    """Round scaled numbers gently to kitchen-friendly fractions or decimals."""
    if value <= 0:
        return 0.0
    if value >= 10:
        return round(value, 1) if value % 1 else float(int(round(value)))
    whole = int(value)
    frac = value - whole
    if frac < 0.08:
        return float(whole) if whole > 0 else round(value, 2)
    for target in _FRIENDLY_STEPS:
        if abs(frac - target) <= 0.06:
            return round(whole + target, 3)
    return round(value, 2)


def _bump_unit_if_sensible(value: float, unit: Unit) -> tuple[float, Unit]:
    """Perform basic metric/spoon unit bumping matching technical-requirement §8."""
    if unit == Unit.tsp and value >= 3 and value % 3 == 0:
        return value / 3.0, Unit.tbsp
    if unit == Unit.ml and value >= 1000:
        return round(value / 1000.0, 2), Unit.l
    if unit == Unit.g and value >= 1000:
        return round(value / 1000.0, 2), Unit.kg
    return value, unit


def _fallback_scale_recipe(recipe: Recipe, servings: int) -> ScaleResult:
    """Deterministic fallback scaler used until ``app.lib.scaler`` is merged.

    Never multiplies ``vague`` or ``missing`` quantities; marks them with
    ``display_hint="adjust_to_taste"``.
    """
    factor = servings / recipe.base_servings
    scaled_items: list[ScaledIngredient] = []
    for ing in recipe.ingredients:
        qty = ing.quantity
        if (
            qty.qualifier in _NON_SCALABLE_QUALIFIERS
            or qty.value is None
            or qty.unit == Unit.to_taste
        ):
            scaled_items.append(
                ScaledIngredient(
                    id=ing.id,
                    quantity=qty.model_copy(deep=True),
                    display_hint="adjust_to_taste",
                )
            )
            continue

        new_val = _round_friendly(qty.value * factor)
        new_val, new_unit = _bump_unit_if_sensible(new_val, qty.unit)
        scaled_items.append(
            ScaledIngredient(
                id=ing.id,
                quantity=Quantity(
                    value=_round_friendly(new_val),
                    unit=new_unit,
                    qualifier=qty.qualifier,
                    source=qty.source,
                    vague_text=qty.vague_text,
                ),
                display_hint=None,
            )
        )

    return ScaleResult(
        servings=servings,
        base_servings=recipe.base_servings,
        base_servings_assumed=recipe.base_servings_assumed,
        ingredients=scaled_items,
    )


def _try_import_teammate_scaler() -> ScalerFn | None:
    """Locate teammate MP's ``lib/scaler.py`` ``scale`` function if merged."""
    for module_path in ("app.lib.scaler", "backend.app.lib.scaler"):
        try:
            module = __import__(module_path, fromlist=["scale"])
        except ImportError:
            continue
        fn = getattr(module, "scale", None)
        if callable(fn):
            return fn
    return None


def _normalize_scale_result(
    raw: ScaleResult | dict[str, Any] | list[Any],
    recipe: Recipe,
    servings: int,
) -> ScaleResult:
    """Normalize teammate scaler output into the schema-exact ``ScaleResult``."""
    if isinstance(raw, ScaleResult):
        return raw
    if isinstance(raw, dict):
        return ScaleResult.model_validate(raw)
    if isinstance(raw, list):
        items = [ScaledIngredient.model_validate(item) for item in raw]
        return ScaleResult(
            servings=servings,
            base_servings=recipe.base_servings,
            base_servings_assumed=recipe.base_servings_assumed,
            ingredients=items,
        )
    raise TypeError(f"Unsupported scaler return type: {type(raw).__name__}")


def _serialize_ingredient(ing: Ingredient) -> dict[str, Any]:
    return ing.model_dump(mode="json")


def _serialize_step(step: Step) -> dict[str, Any]:
    data = step.model_dump(mode="json")
    data["step_number"] = step.order
    return data


def _default_photo_fallback(step: Step) -> PhotoFeedback:
    return PhotoFeedback(
        on_track=None,
        matched_step_id=step.id,
        observations=[
            LocalizedText(
                en="I could not analyze the photo reliably right now.",
                hi="मैं अभी इस फ़ोटो का भरोसेमंद विश्लेषण नहीं कर सका।",
            )
        ],
        advice=LocalizedText(
            en=(
                f"Please try another well-lit photo for Step {step.order}, "
                "or compare directly with the recipe cue."
            ),
            hi=(
                f"कृपया चरण {step.order} के लिए अच्छी रोशनी में एक और फ़ोटो भेजें, "
                "या रेसिपी के संकेत से सीधे मिलाएँ।"
            ),
        ),
    )


def _run_bedrock_photo_check(
    ctx: ChatToolContext,
    step: Step,
    linked_ingredients: list[Ingredient],
) -> PhotoFeedback:
    """Evaluate an attached dish photo using a Strands multimodal Agent."""
    if ctx.model is None:
        return _default_photo_fallback(step)

    system_prompt = load_prompt("dish_photo_check.md")
    ing_lines = [
        f"- {ing.name.en or ing.id} ({ing.id}): "
        f"{ing.quantity.value if ing.quantity.value is not None else 'unspecified'} "
        f"{ing.quantity.unit.value} [{ing.quantity.qualifier.value}]"
        for ing in linked_ingredients
    ]
    cue_text = step.cue.en if step.cue and step.cue.en else "None specified"
    prompt_text = (
        f"Recipe: {ctx.recipe.title.en or ctx.recipe.id}\n"
        f"Target step: Step {step.order} (id: {step.id}, stage: {step.stage.value})\n"
        f"Step instruction: {step.text.en or ''}\n"
        f"Expected cue ({step.cue_type.value if step.cue_type else 'none'}): {cue_text}\n"
        f"Linked ingredients:\n"
        + ("\n".join(ing_lines) if ing_lines else "- None listed")
        + f"\nUser display language: {ctx.language}\n"
        "Analyze the attached dish photo and return PhotoFeedback."
    )

    def _invoke(validation_hint: str | None) -> PhotoFeedback:
        text = f"{prompt_text}\n\n{validation_hint}" if validation_hint else prompt_text
        vision_agent = Agent(
            model=ctx.model,
            system_prompt=system_prompt,
            callback_handler=None,
        )
        content_blocks: list[dict[str, Any]] = [
            {"text": text},
            {
                "image": {
                    "format": ctx.photo_format,
                    "source": {"bytes": ctx.photo_bytes},
                }
            },
        ]
        result = vision_agent.structured_output(PhotoFeedback, content_blocks)
        if not result.matched_step_id:
            result = result.model_copy(update={"matched_step_id": step.id})
        return result

    feedback, _used_fallback = run_structured_with_reliability(
        stage="dish_photo_check",
        input_summary_obj={
            "recipe_id": ctx.recipe.id,
            "step_id": step.id,
            "photo_bytes_len": len(ctx.photo_bytes or b""),
        },
        invoke_once=_invoke,
        output_model=PhotoFeedback,
        fallback_factory=lambda _exc: _default_photo_fallback(step),
        timeout_s=ctx.timeout_s,
        max_retries=ctx.max_retries,
        recipe_id=ctx.recipe.id,
        session_id=ctx.session_id,
    )
    return feedback


def build_chat_tools(ctx: ChatToolContext) -> list[Any]:
    """Build and bind the six CookingChatAgent Strands ``@tool`` functions."""

    @tool
    def get_recipe() -> dict[str, Any]:
        """Return the full original recipe including ingredients, steps, cues, and open uncertainties."""
        ctx.record_tool_call("get_recipe")
        recipe = ctx.recipe
        vague_or_missing = [
            ing.id
            for ing in recipe.ingredients
            if ing.quantity.qualifier in _NON_SCALABLE_QUALIFIERS
            or ing.quantity.value is None
        ]
        open_uncertainties = [
            u.model_dump(mode="json")
            for u in recipe.uncertainties
            if u.state.value == "open"
        ]
        return {
            "data_origin": "original_recipe",
            "id": recipe.id,
            "kind": recipe.kind.value,
            "status": recipe.status.value,
            "title": recipe.title.model_dump(mode="json"),
            "summary": recipe.summary.model_dump(mode="json") if recipe.summary else None,
            "base_servings": recipe.base_servings,
            "base_servings_assumed": recipe.base_servings_assumed,
            "ingredients": [_serialize_ingredient(i) for i in recipe.ingredients],
            "vague_or_missing_ingredient_ids": vague_or_missing,
            "steps": [_serialize_step(s) for s in sorted(recipe.steps, key=lambda x: x.order)],
            "open_uncertainties": open_uncertainties,
        }

    @tool
    def scale_recipe(servings: int) -> dict[str, Any]:
        """Scale exact/approximate recipe quantities to the requested servings without scaling vague or missing items."""
        ctx.record_tool_call("scale_recipe")
        if not isinstance(servings, int) or servings < 1:
            return {
                "error": "servings must be a positive integer (>= 1).",
                "original_recipe_modified": False,
            }

        scaler = ctx.scaler_fn or _try_import_teammate_scaler()
        using_fallback = scaler is None
        if scaler is not None:
            raw = scaler(ctx.recipe, servings)
            result = _normalize_scale_result(raw, ctx.recipe, servings)
        else:
            result = _fallback_scale_recipe(ctx.recipe, servings)

        ing_lookup = {ing.id: ing for ing in ctx.recipe.ingredients}
        enriched_ingredients = []
        for item in result.ingredients:
            orig = ing_lookup.get(item.id)
            enriched_ingredients.append(
                {
                    **item.model_dump(mode="json"),
                    "name": orig.name.model_dump(mode="json") if orig else None,
                    "original_quantity": (
                        orig.quantity.model_dump(mode="json") if orig else None
                    ),
                }
            )

        return {
            "data_origin": "scaled_from_recipe",
            "original_recipe_modified": False,
            "using_fallback_scaler": using_fallback,
            "servings": result.servings,
            "base_servings": result.base_servings,
            "base_servings_assumed": result.base_servings_assumed,
            "ingredients": enriched_ingredients,
        }

    @tool
    def get_step(step_id: str) -> dict[str, Any]:
        """Look up a specific recipe step by ID (e.g. 'step_2') or step number (e.g. '2'), including cues and ingredients."""
        ctx.record_tool_call("get_step")
        step = _find_step(ctx.recipe, step_id)
        if step is None:
            return {
                "found": False,
                "data_origin": "original_recipe",
                "error": f"Step '{step_id}' was not found in this recipe.",
                "available_steps": [
                    {"id": s.id, "step_number": s.order}
                    for s in sorted(ctx.recipe.steps, key=lambda x: x.order)
                ],
            }

        ing_map = {ing.id: ing for ing in ctx.recipe.ingredients}
        linked_ingredients = [
            _serialize_ingredient(ing_map[iid])
            for iid in step.ingredient_ids
            if iid in ing_map
        ]
        related_ids = set(step.uncertainty_ids)
        for iid in step.ingredient_ids:
            if iid in ing_map:
                related_ids.update(ing_map[iid].uncertainty_ids)
        related_uncertainties = [
            u.model_dump(mode="json")
            for u in ctx.recipe.uncertainties
            if u.id in related_ids
            or (u.target.get("kind") == "step" and u.target.get("id") == step.id)
            or (
                u.target.get("kind") == "ingredient"
                and u.target.get("id") in step.ingredient_ids
            )
        ]

        return {
            "found": True,
            "data_origin": "original_recipe",
            "step": _serialize_step(step),
            "ingredients": linked_ingredients,
            "uncertainties": related_uncertainties,
        }

    @tool
    def suggest_substitution(ingredient_id: str, reason: str = "") -> dict[str, Any]:
        """Suggest substitutions for an ingredient in the recipe, clearly labeled as suggestions separate from the original recipe."""
        ctx.record_tool_call("suggest_substitution")
        ingredient = _find_ingredient(ctx.recipe, ingredient_id)
        if ingredient is None:
            return {
                "found": False,
                "is_suggestion": True,
                "source": "agent_suggestion",
                "error": f"Ingredient '{ingredient_id}' was not found in this recipe.",
                "available_ingredients": [
                    {"id": i.id, "name": i.name.model_dump(mode="json")}
                    for i in ctx.recipe.ingredients
                ],
            }

        if ctx.substitution_fn is not None:
            sub_result = ctx.substitution_fn(
                ctx.recipe, ingredient, reason, ctx.language
            )
            return {
                "found": True,
                "status": "ok",
                "is_suggestion": True,
                "source": "agent_suggestion",
                "original_recipe_modified": False,
                "original_ingredient": _serialize_ingredient(ingredient),
                "reason": reason,
                **sub_result.model_dump(mode="json"),
            }

        return {
            "found": True,
            "status": "delegate_unavailable",
            "is_suggestion": True,
            "source": "agent_suggestion",
            "original_recipe_modified": False,
            "ingredient_id": ingredient.id,
            "original_ingredient": _serialize_ingredient(ingredient),
            "reason": reason,
            "options": [],
            "note": (
                "SubstitutionAgent (T-29) is not connected yet. Share general "
                "substitution ideas clearly labeled as suggestions, and do not "
                "present invented quantities as original recipe measurements."
            ),
        }

    @tool
    def apply_taste_preferences(text: str) -> dict[str, Any]:
        """Generate taste-based modification suggestions (e.g. 'less sweet') without mutating the original recipe."""
        ctx.record_tool_call("apply_taste_preferences")
        effective_text = text.strip() or (
            ctx.user_preferences.taste_text.strip()
            if ctx.user_preferences and ctx.user_preferences.taste_text
            else ""
        )
        if not effective_text:
            return {
                "status": "missing_preferences",
                "is_suggestion": True,
                "source": "agent_suggestion",
                "original_recipe_modified": False,
                "note": "No taste preference text was provided or saved.",
            }

        if ctx.taste_fn is not None:
            customise_result = ctx.taste_fn(
                ctx.recipe, effective_text, ctx.user_preferences, ctx.language
            )
            return {
                "status": "ok",
                "is_suggestion": True,
                "source": "agent_suggestion",
                "original_recipe_modified": False,
                "preferences_text": effective_text,
                **customise_result.model_dump(mode="json", by_alias=True),
            }

        return {
            "status": "delegate_unavailable",
            "is_suggestion": True,
            "source": "agent_suggestion",
            "original_recipe_modified": False,
            "preferences_text": effective_text,
            "saved_preferences": (
                ctx.user_preferences.model_dump(mode="json")
                if ctx.user_preferences
                else None
            ),
            "original_ingredients": [_serialize_ingredient(i) for i in ctx.recipe.ingredients],
            "changes": [],
            "apply_hint": "PATCH /recipes/{id}",
            "note": (
                "TasteAgent (T-29) is not connected yet. Explain what the original "
                "recipe specifies (noting any vague/missing quantities) and give "
                "clearly labeled qualitative suggestions without inventing exact "
                "original measurements or claiming changes were saved."
            ),
        }

    @tool
    def check_dish_photo(step_id: str) -> dict[str, Any]:
        """Compare the attached dish photo against the target recipe step and its expected sensory cue."""
        ctx.record_tool_call("check_dish_photo")
        step = _find_step(ctx.recipe, step_id)
        if step is None:
            return {
                "available": False,
                "error": f"Step '{step_id}' was not found in this recipe.",
                "available_steps": [
                    {"id": s.id, "step_number": s.order}
                    for s in sorted(ctx.recipe.steps, key=lambda x: x.order)
                ],
            }

        if not ctx.photo_bytes:
            return {
                "available": False,
                "matched_step_id": step.id,
                "step_number": step.order,
                "reason": "No dish photo was attached to this message.",
            }

        ing_map = {ing.id: ing for ing in ctx.recipe.ingredients}
        linked_ingredients = [
            ing_map[iid] for iid in step.ingredient_ids if iid in ing_map
        ]

        if ctx.photo_checker_fn is not None:
            feedback = ctx.photo_checker_fn(
                ctx.recipe,
                step,
                ctx.photo_bytes,
                ctx.photo_format,
                ctx.language,
            )
        else:
            feedback = _run_bedrock_photo_check(ctx, step, linked_ingredients)

        if not feedback.matched_step_id:
            feedback = feedback.model_copy(update={"matched_step_id": step.id})

        ctx.last_photo_feedback = feedback
        return {
            "available": True,
            "is_suggestion": True,
            "source": "agent_suggestion",
            "step_number": step.order,
            "photo_feedback": feedback.model_dump(mode="json"),
        }

    return [
        get_recipe,
        scale_recipe,
        get_step,
        suggest_substitution,
        apply_taste_preferences,
        check_dish_photo,
    ]
