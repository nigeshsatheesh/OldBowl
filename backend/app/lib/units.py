"""Canonical unit helpers, conversions, bumping, and friendly fractions (T-10)."""

from __future__ import annotations

import math

from app.models.recipe import Unit

from .lexicon import normalize_unit_alias

CANONICAL_UNITS: tuple[Unit, ...] = tuple(Unit)

# Conversion factors to base units within each physical dimension.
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

_FRIENDLY_FRACTIONS: tuple[tuple[float, str], ...] = (
    (0.0, ""),
    (0.25, "¼"),
    (1.0 / 3.0, "⅓"),
    (0.5, "½"),
    (2.0 / 3.0, "⅔"),
    (0.75, "¾"),
    (1.0, ""),
)

_EPSILON = 1e-6


def normalize_unit(raw: str | Unit) -> Unit:
    """Convert a string alias or ``Unit`` enum into a canonical ``Unit`` value."""
    if isinstance(raw, Unit):
        return raw
    if not isinstance(raw, str):
        return Unit.other
    try:
        return Unit(raw.strip().lower())
    except ValueError:
        unit, _ = normalize_unit_alias(raw)
        return unit


def _dimension_table(unit: Unit) -> dict[Unit, float] | None:
    if unit in _VOLUME_TO_ML:
        return _VOLUME_TO_ML
    if unit in _WEIGHT_TO_G:
        return _WEIGHT_TO_G
    return None


def can_convert(from_unit: Unit | str, to_unit: Unit | str) -> bool:
    """Return True if ``from_unit`` and ``to_unit`` share a convertible dimension."""
    src = normalize_unit(from_unit)
    dst = normalize_unit(to_unit)
    if src == dst:
        return True
    src_table = _dimension_table(src)
    return src_table is not None and dst in src_table


def convert_quantity(
    value: float,
    from_unit: Unit | str,
    to_unit: Unit | str,
) -> float:
    """Convert ``value`` between compatible units (volume or weight).

    Supported conversions: ``tsp ↔ tbsp ↔ cup ↔ ml ↔ l`` and ``g ↔ kg``.
    Raises ``ValueError`` if the units are incompatible or non-convertible.
    """
    src = normalize_unit(from_unit)
    dst = normalize_unit(to_unit)
    if src == dst:
        return float(value)

    src_table = _dimension_table(src)
    if src_table is None or dst not in src_table:
        raise ValueError(f"Cannot convert unit '{src.value}' to '{dst.value}'.")

    base_amount = float(value) * src_table[src]
    return base_amount / src_table[dst]


def bump_unit(value: float, unit: Unit | str) -> tuple[float, Unit]:
    """Promote or demote units to keep scaled quantities readable.

    Examples:
        - ``12 tsp`` → ``(4.0, Unit.tbsp)``
        - ``16 tbsp`` → ``(1.0, Unit.cup)``
        - ``1500 ml`` → ``(1.5, Unit.l)``
        - ``1500 g`` → ``(1.5, Unit.kg)``
        - ``0.2 kg`` → ``(200.0, Unit.g)``
        - ``0.2 l`` → ``(200.0, Unit.ml)``
    """
    canonical = normalize_unit(unit)
    amount = float(value)
    if amount <= 0:
        return amount, canonical

    if canonical == Unit.tsp:
        if amount + _EPSILON >= 48.0:
            return convert_quantity(amount, Unit.tsp, Unit.cup), Unit.cup
        if amount + _EPSILON >= 3.0:
            tbsp = convert_quantity(amount, Unit.tsp, Unit.tbsp)
            if tbsp + _EPSILON >= 16.0:
                return convert_quantity(tbsp, Unit.tbsp, Unit.cup), Unit.cup
            return tbsp, Unit.tbsp
    elif canonical == Unit.tbsp:
        if amount + _EPSILON >= 16.0:
            return convert_quantity(amount, Unit.tbsp, Unit.cup), Unit.cup
    elif canonical == Unit.ml:
        if amount + _EPSILON >= 1000.0:
            return convert_quantity(amount, Unit.ml, Unit.l), Unit.l
    elif canonical == Unit.l:
        if amount < 0.25 - _EPSILON:
            return convert_quantity(amount, Unit.l, Unit.ml), Unit.ml
    elif canonical == Unit.g:
        if amount + _EPSILON >= 1000.0:
            return convert_quantity(amount, Unit.g, Unit.kg), Unit.kg
    elif canonical == Unit.kg:
        if amount < 0.25 - _EPSILON:
            return convert_quantity(amount, Unit.kg, Unit.g), Unit.g

    return amount, canonical


def round_friendly_fraction(value: float) -> float:
    """Round ``value`` to the nearest culinary fraction (0, ¼, ⅓, ½, ⅔, ¾, 1)."""
    amount = float(value)
    if amount <= 0:
        return 0.0

    whole = math.floor(amount)
    frac = amount - whole
    best_frac = min(_FRIENDLY_FRACTIONS, key=lambda item: abs(frac - item[0]))[0]
    result = whole + best_frac
    # Keep 1/3 and 2/3 to 4 decimal places so JSON stays readable and accurate.
    return round(result, 4)


def format_fraction(value: float) -> str:
    """Format a positive numeric value using Unicode fractions (¼, ⅓, ½, ⅔, ¾)."""
    amount = float(value)
    if amount == 0:
        return "0"

    sign = "-" if amount < 0 else ""
    abs_val = abs(amount)
    whole = math.floor(abs_val)
    frac = abs_val - whole

    nearest_val, nearest_glyph = min(
        _FRIENDLY_FRACTIONS, key=lambda item: abs(frac - item[0])
    )
    if abs(frac - nearest_val) <= 0.04:
        if nearest_val == 1.0:
            return f"{sign}{whole + 1}"
        if nearest_val == 0.0:
            return f"{sign}{whole}"
        if whole == 0:
            return f"{sign}{nearest_glyph}"
        return f"{sign}{whole} {nearest_glyph}"

    formatted = f"{abs_val:.2f}".rstrip("0").rstrip(".")
    return f"{sign}{formatted}"


def format_quantity(
    value: float | None,
    unit: Unit | str,
    vague_text: str | None = None,
) -> str:
    """Format a recipe quantity for display."""
    canonical = normalize_unit(unit)
    if value is None:
        if vague_text:
            return vague_text
        if canonical == Unit.to_taste:
            return "to taste"
        return canonical.value

    num_str = format_fraction(value)
    if canonical == Unit.to_taste:
        return "to taste"
    if canonical == Unit.other:
        return num_str
    return f"{num_str} {canonical.value}"
