"""Unit tests for app.lib.units (T-10)."""

from __future__ import annotations

import pytest

from app.lib.units import (
    CANONICAL_UNITS,
    bump_unit,
    can_convert,
    convert_quantity,
    format_fraction,
    format_quantity,
    normalize_unit,
    round_friendly_fraction,
)
from app.models.recipe import Unit


def test_canonical_units_matches_schema_enum() -> None:
    expected = {
        "tsp",
        "tbsp",
        "cup",
        "ml",
        "l",
        "g",
        "kg",
        "piece",
        "pinch",
        "handful",
        "to_taste",
        "other",
    }
    assert {u.value for u in CANONICAL_UNITS} == expected


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        (Unit.tbsp, Unit.tbsp),
        ("tsp", Unit.tsp),
        ("chammach", Unit.tbsp),
        ("chamach", Unit.tbsp),
        ("katori", Unit.cup),
        ("kilo", Unit.kg),
        ("litre", Unit.l),
        ("swadanusar", Unit.to_taste),
        ("unknown_unit_xyz", Unit.other),
    ],
)
def test_normalize_unit(raw: str | Unit, expected: Unit) -> None:
    assert normalize_unit(raw) == expected


def test_volume_and_weight_conversions() -> None:
    assert convert_quantity(3, Unit.tsp, Unit.tbsp) == pytest.approx(1.0)
    assert convert_quantity(2, Unit.tbsp, Unit.tsp) == pytest.approx(6.0)
    assert convert_quantity(1, Unit.tbsp, Unit.ml) == pytest.approx(15.0)
    assert convert_quantity(1, Unit.tsp, Unit.ml) == pytest.approx(5.0)
    assert convert_quantity(1, Unit.cup, Unit.ml) == pytest.approx(240.0)
    assert convert_quantity(480, Unit.ml, Unit.cup) == pytest.approx(2.0)
    assert convert_quantity(1.5, Unit.kg, Unit.g) == pytest.approx(1500.0)
    assert convert_quantity(250, Unit.g, Unit.kg) == pytest.approx(0.25)
    assert convert_quantity(500, Unit.ml, Unit.l) == pytest.approx(0.5)


def test_incompatible_conversion_raises() -> None:
    assert not can_convert(Unit.g, Unit.ml)
    assert not can_convert(Unit.pinch, Unit.tsp)
    with pytest.raises(ValueError):
        convert_quantity(10, Unit.g, Unit.ml)


@pytest.mark.parametrize(
    ("value", "unit", "expected_val", "expected_unit"),
    [
        (12, Unit.tsp, 4.0, Unit.tbsp),
        (3, Unit.tsp, 1.0, Unit.tbsp),
        (16, Unit.tbsp, 1.0, Unit.cup),
        (48, Unit.tsp, 1.0, Unit.cup),
        (1500, Unit.ml, 1.5, Unit.l),
        (1000, Unit.g, 1.0, Unit.kg),
        (0.2, Unit.kg, 200.0, Unit.g),
        (0.1, Unit.l, 100.0, Unit.ml),
        (0.5, Unit.cup, 0.5, Unit.cup),
        (2, Unit.tsp, 2.0, Unit.tsp),
    ],
)
def test_bump_unit(
    value: float,
    unit: Unit,
    expected_val: float,
    expected_unit: Unit,
) -> None:
    bumped_val, bumped_unit = bump_unit(value, unit)
    assert bumped_val == pytest.approx(expected_val)
    assert bumped_unit == expected_unit


@pytest.mark.parametrize(
    ("value", "expected"),
    [
        (0.0, "0"),
        (0.25, "¼"),
        (0.33, "⅓"),
        (0.5, "½"),
        (0.67, "⅔"),
        (0.75, "¾"),
        (1.0, "1"),
        (1.5, "1 ½"),
        (2.25, "2 ¼"),
        (4.0, "4"),
    ],
)
def test_format_fraction(value: float, expected: str) -> None:
    assert format_fraction(value) == expected


def test_round_friendly_fraction() -> None:
    assert round_friendly_fraction(0.26) == pytest.approx(0.25)
    assert round_friendly_fraction(0.34) == pytest.approx(1.0 / 3.0, abs=1e-3)
    assert round_friendly_fraction(0.49) == pytest.approx(0.5)
    assert round_friendly_fraction(0.74) == pytest.approx(0.75)
    assert round_friendly_fraction(1.98) == pytest.approx(2.0)


def test_format_quantity() -> None:
    assert format_quantity(0.5, Unit.cup) == "½ cup"
    assert format_quantity(None, Unit.to_taste, vague_text="thoda sa") == "thoda sa"
    assert format_quantity(None, Unit.to_taste) == "to taste"
