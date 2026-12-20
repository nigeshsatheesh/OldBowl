"""Deterministic, non-LLM helper libraries for Old Bowl (units, scaler, lexicon)."""

from .lexicon import (
    APPROX_UNIT_ALIASES,
    HINDI_NUMBERS,
    UNIT_ALIASES,
    VAGUE_PHRASES,
    find_vague_phrases,
    is_vague_phrase,
    normalize_unit_alias,
    parse_hindi_number,
)
from .scaler import scale
from .units import (
    CANONICAL_UNITS,
    bump_unit,
    can_convert,
    convert_quantity,
    format_fraction,
    format_quantity,
    normalize_unit,
    round_friendly_fraction,
)

__all__ = [
    "APPROX_UNIT_ALIASES",
    "CANONICAL_UNITS",
    "HINDI_NUMBERS",
    "UNIT_ALIASES",
    "VAGUE_PHRASES",
    "bump_unit",
    "can_convert",
    "convert_quantity",
    "find_vague_phrases",
    "format_fraction",
    "format_quantity",
    "is_vague_phrase",
    "normalize_unit",
    "normalize_unit_alias",
    "parse_hindi_number",
    "round_friendly_fraction",
    "scale",
]
