"""Deterministic recipe serving scaler (T-10, backend-schema.md §5.1)."""

from __future__ import annotations

from copy import deepcopy
from typing import Any

from app.models.recipe import Qualifier, Recipe, Unit

from .units import bump_unit, normalize_unit, round_friendly_fraction

_ADJUST_TO_TASTE = "adjust_to_taste"
_NON_SCALED_QUALIFIERS = frozenset({Qualifier.vague.value, Qualifier.missing.value})
_CONTINUOUS_METRIC_UNITS = frozenset({Unit.g, Unit.ml})


def _round_scaled_value(value: float, unit: Unit) -> float:
    """Round scaled numbers cleanly while avoiding zeroing out small positive amounts."""
    if unit in _CONTINUOUS_METRIC_UNITS:
        return float(round(value)) if value >= 10.0 else round(value, 1)

    if value < 0.125:
        return round(value, 2)

    rounded = round_friendly_fraction(value)
    return rounded if rounded > 0 else round(value, 2)


def _scale_single_quantity(quantity: dict[str, Any], factor: float) -> tuple[dict[str, Any], str | None]:
    """Scale one quantity dict and return ``(new_quantity, display_hint)``."""
    qty = deepcopy(quantity)
    raw_qualifier = qty.get("qualifier")
    qualifier = (
        raw_qualifier.value if isinstance(raw_qualifier, Qualifier) else str(raw_qualifier or "")
    )
    value = qty.get("value")

    if qualifier in _NON_SCALED_QUALIFIERS or value is None:
        return qty, _ADJUST_TO_TASTE

    unit = normalize_unit(qty.get("unit", Unit.other))
    scaled_raw = float(value) * factor
    bumped_value, bumped_unit = bump_unit(scaled_raw, unit)
    rounded_value = _round_scaled_value(bumped_value, bumped_unit)

    # Re-check unit promotion in case rounding pushed e.g. 2.95 tsp -> 3.0 tsp.
    final_value, final_unit = bump_unit(rounded_value, bumped_unit)
    final_value = _round_scaled_value(final_value, final_unit)

    qty["value"] = final_value
    qty["unit"] = final_unit.value
    qty["qualifier"] = qualifier
    return qty, None


def scale(recipe: dict[str, Any] | Recipe, servings: int) -> dict[str, Any]:
    """Scale a recipe's ingredients to ``servings`` following ``ScaleResult`` schema.

    Rules (``technical-requirement.md §8``, ``backend-schema.md §5.1``):
      - ``exact`` and ``approx`` numeric quantities are multiplied by
        ``servings / base_servings``, sensibly unit-bumped, and rounded to
        friendly fractions (¼, ⅓, ½, ¾).
      - ``vague`` and ``missing`` quantities (or ``value=None``) are left
        unchanged and receive ``display_hint: "adjust_to_taste"``.
    """
    if isinstance(servings, bool) or not isinstance(servings, int) or servings < 1:
        raise ValueError(f"servings must be a positive integer, got {servings!r}.")

    data = recipe.model_dump(mode="json") if hasattr(recipe, "model_dump") else recipe

    base_servings = int(data.get("base_servings") or 4)
    if base_servings < 1:
        raise ValueError(f"base_servings must be a positive integer, got {base_servings!r}.")

    base_servings_assumed = bool(data.get("base_servings_assumed", True))
    factor = servings / base_servings

    scaled_ingredients: list[dict[str, Any]] = []
    for ing in data.get("ingredients", []):
        ing_id = ing["id"]
        scaled_qty, display_hint = _scale_single_quantity(ing["quantity"], factor)
        scaled_ingredients.append(
            {
                "id": ing_id,
                "quantity": scaled_qty,
                "display_hint": display_hint,
            }
        )

    return {
        "servings": servings,
        "base_servings": base_servings,
        "base_servings_assumed": base_servings_assumed,
        "ingredients": scaled_ingredients,
    }
