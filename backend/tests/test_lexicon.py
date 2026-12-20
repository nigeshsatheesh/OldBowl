"""Unit tests for app.lib.lexicon (T-27)."""

from __future__ import annotations

import pytest

from app.lib.lexicon import (
    HINDI_NUMBERS,
    UNIT_ALIASES,
    VAGUE_PHRASES,
    find_vague_phrases,
    is_vague_phrase,
    normalize_unit_alias,
    parse_hindi_number,
)
from app.models.recipe import Unit


@pytest.mark.parametrize(
    ("word", "expected"),
    [
        ("ek", 1.0),
        ("do", 2.0),
        ("teen", 3.0),
        ("chaar", 4.0),
        ("paanch", 5.0),
        ("aadha", 0.5),
        ("dedh", 1.5),
        ("dhai", 2.5),
        ("sawa", 1.25),
        ("paune", 0.75),
        ("ढाई", 2.5),
        ("डेढ़", 1.5),
        ("1 1/2", 1.5),
        ("3/4", 0.75),
        ("2.5", 2.5),
        ("unknown", None),
    ],
)
def test_parse_hindi_number(word: str, expected: float | None) -> None:
    actual = parse_hindi_number(word)
    if expected is None:
        assert actual is None
    else:
        assert actual == pytest.approx(expected)


def test_core_lexicon_entries_present() -> None:
    for term in ("ek", "do", "teen", "chaar", "aadha", "dedh", "dhai"):
        assert term in HINDI_NUMBERS
    for phrase in ("thoda sa", "ek mutthi", "andaaze se", "zara", "swadanusar"):
        assert phrase in VAGUE_PHRASES
    assert UNIT_ALIASES["chammach"] == Unit.tbsp
    assert UNIT_ALIASES["chamach"] == Unit.tbsp
    assert UNIT_ALIASES["katori"] == Unit.cup
    assert UNIT_ALIASES["kilo"] == Unit.kg
    assert UNIT_ALIASES["litre"] == Unit.l


@pytest.mark.parametrize(
    ("raw", "expected_unit", "expected_approx"),
    [
        ("chammach", Unit.tbsp, True),
        ("chamach", Unit.tbsp, True),
        ("katori", Unit.cup, True),
        ("kilo", Unit.kg, False),
        ("litre", Unit.l, False),
        ("chota chammach", Unit.tsp, False),
        ("चम्मच", Unit.tbsp, False),
        ("cutlery", Unit.other, False),
    ],
)
def test_normalize_unit_alias(
    raw: str,
    expected_unit: Unit,
    expected_approx: bool,
) -> None:
    unit, is_approx = normalize_unit_alias(raw)
    assert unit == expected_unit
    assert is_approx is expected_approx


def test_vague_phrase_detection_longest_match_no_duplicates() -> None:
    text = "Cheeni thoda sa daalo, ek mutthi kaju-badam aur namak swadanusar."
    matches = find_vague_phrases(text)
    assert "thoda sa" in matches
    assert "thoda" not in matches  # masked by longer phrase
    assert "ek mutthi" in matches
    assert "swadanusar" in matches
    assert is_vague_phrase(text) is True
    assert is_vague_phrase("Ek kilo gajar kaddukas kar lo.") is False
