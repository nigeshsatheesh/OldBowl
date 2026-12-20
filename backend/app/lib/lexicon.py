"""Hindi/Hinglish lexicon for numbers, vague phrases, and unit aliases (T-27).

Shared with unit conversion helpers and AI prompt workflows so vague terms
such as ``thoda sa`` or ``ek mutthi`` are consistently recognised without
inventing numeric quantities.
"""

from __future__ import annotations

import re

from app.models.recipe import Unit

# Hindi / Hinglish / Devanagari number words mapped to numeric values.
HINDI_NUMBERS: dict[str, float] = {
    # Fractions and mixed numbers
    "paav": 0.25,
    "pav": 0.25,
    "pao": 0.25,
    "chauthai": 0.25,
    "ek chauthai": 0.25,
    "aadha": 0.5,
    "adha": 0.5,
    "aadh": 0.5,
    "aadhi": 0.5,
    "adhi": 0.5,
    "half": 0.5,
    "paune": 0.75,
    "paun": 0.75,
    "teen chauthai": 0.75,
    "sawa": 1.25,
    "sava": 1.25,
    "dedh": 1.5,
    "derh": 1.5,
    "dhai": 2.5,
    "dhaai": 2.5,
    "adhai": 2.5,
    "saade teen": 3.5,
    "sadhe teen": 3.5,
    "saade chaar": 4.5,
    "sadhe char": 4.5,
    # Cardinals (romanised)
    "shunya": 0.0,
    "ek": 1.0,
    "one": 1.0,
    "do": 2.0,
    "two": 2.0,
    "teen": 3.0,
    "tin": 3.0,
    "three": 3.0,
    "chaar": 4.0,
    "char": 4.0,
    "four": 4.0,
    "paanch": 5.0,
    "panch": 5.0,
    "five": 5.0,
    "chhe": 6.0,
    "chhah": 6.0,
    "che": 6.0,
    "six": 6.0,
    "saat": 7.0,
    "sat": 7.0,
    "seven": 7.0,
    "aath": 8.0,
    "ath": 8.0,
    "eight": 8.0,
    "nau": 9.0,
    "nine": 9.0,
    "das": 10.0,
    "ten": 10.0,
    "gyarah": 11.0,
    "barah": 12.0,
    "terah": 13.0,
    "chaudah": 14.0,
    "pandrah": 15.0,
    "bees": 20.0,
    "pachchees": 25.0,
    "pachchis": 25.0,
    "tees": 30.0,
    "pachas": 50.0,
    "sau": 100.0,
    # Devanagari equivalents
    "पाव": 0.25,
    "आधा": 0.5,
    "आधी": 0.5,
    "पौन": 0.75,
    "पौने": 0.75,
    "सवा": 1.25,
    "डेढ़": 1.5,
    "ढाई": 2.5,
    "एक": 1.0,
    "दो": 2.0,
    "तीन": 3.0,
    "चार": 4.0,
    "पांच": 5.0,
    "पाँच": 5.0,
    "छह": 6.0,
    "सात": 7.0,
    "आठ": 8.0,
    "नौ": 9.0,
    "दस": 10.0,
    "बारह": 12.0,
    "पंद्रह": 15.0,
    "बीस": 20.0,
    "सौ": 100.0,
}

# Vague quantity phrases commonly used in spoken Indian recipes (ordered longest-first
# for deterministic matching).
VAGUE_PHRASES: tuple[str, ...] = tuple(
    sorted(
        {
            # Hinglish / Hindi (romanised)
            "thoda sa",
            "thoda",
            "thodi si",
            "thodi",
            "thode se",
            "thode",
            "ek mutthi",
            "mutthi bhar",
            "mutthi",
            "andaaze se",
            "andaze se",
            "andaz se",
            "andaaz se",
            "zara sa",
            "zara si",
            "zara",
            "jara sa",
            "jara",
            "swadanusar",
            "swad anusaar",
            "swad anusar",
            "swad ke hisab se",
            "swad ke hisaab se",
            "hisab se",
            "hisaab se",
            "apne hisab se",
            "apne hisaab se",
            "jarurat ke hisab se",
            "zaroorat anusaar",
            "zaroorat ke hisaab se",
            "chutki bhar",
            "ek chutki",
            "halka sa",
            "halki si",
            "naam bhar",
            "kuch",
            "jitna chahiye",
            "jitna lage",
            "bhar ke",
            # English
            "to taste",
            "as needed",
            "as required",
            "a bit",
            "a little",
            "little bit",
            "a splash",
            "a dash",
            "a handful",
            "a pinch",
            "some",
            "roughly",
            "approximately",
            "about",
            "eyeball",
            # Devanagari
            "थोड़ा सा",
            "थोड़ा",
            "थोड़ी सी",
            "थोड़ी",
            "थोड़े से",
            "एक मुट्ठी",
            "मुट्ठी भर",
            "अंदाज़े से",
            "अंदाजे से",
            "ज़रा सा",
            "ज़रा",
            "स्वादानुसार",
            "हिसाब से",
            "चुटकी भर",
            "एक चुटकी",
            "हल्का सा",
        },
        key=lambda phrase: (-len(phrase), phrase),
    )
)

# Aliases that map to approximate household measures (e.g., katori -> cup flagged approx).
APPROX_UNIT_ALIASES: frozenset[str] = frozenset(
    {
        "katori",
        "katorii",
        "katoris",
        "pyala",
        "pyali",
        "chammach",
        "chamach",
        "chamch",
        "कटोरी",
        "प्याला",
        "प्याली",
    }
)

# English, Hinglish, and Devanagari unit aliases mapped to canonical Unit enum values
# from backend-schema.md §2.
UNIT_ALIASES: dict[str, Unit] = {
    # Teaspoon
    "tsp": Unit.tsp,
    "tsp.": Unit.tsp,
    "t.s.p": Unit.tsp,
    "t.s.p.": Unit.tsp,
    "teaspoon": Unit.tsp,
    "teaspoons": Unit.tsp,
    "tea spoon": Unit.tsp,
    "tea spoons": Unit.tsp,
    "chota chammach": Unit.tsp,
    "chhota chammach": Unit.tsp,
    "choti chammach": Unit.tsp,
    "chhoti chammach": Unit.tsp,
    "chota chamach": Unit.tsp,
    "chhota chamach": Unit.tsp,
    "छोटा चम्मच": Unit.tsp,
    "छोटी चम्मच": Unit.tsp,
    # Tablespoon
    "tbsp": Unit.tbsp,
    "tbsp.": Unit.tbsp,
    "t.b.s.p": Unit.tbsp,
    "t.b.s.p.": Unit.tbsp,
    "tablespoon": Unit.tbsp,
    "tablespoons": Unit.tbsp,
    "table spoon": Unit.tbsp,
    "table spoons": Unit.tbsp,
    "bada chammach": Unit.tbsp,
    "badi chammach": Unit.tbsp,
    "bada chamach": Unit.tbsp,
    "badi chamach": Unit.tbsp,
    "chammach": Unit.tbsp,
    "chamach": Unit.tbsp,
    "chamch": Unit.tbsp,
    "चम्मच": Unit.tbsp,
    "बड़ा चम्मच": Unit.tbsp,
    "बड़ी चम्मच": Unit.tbsp,
    # Cup / katori
    "cup": Unit.cup,
    "cups": Unit.cup,
    "katori": Unit.cup,
    "katorii": Unit.cup,
    "katoris": Unit.cup,
    "pyala": Unit.cup,
    "pyali": Unit.cup,
    "कप": Unit.cup,
    "कटोरी": Unit.cup,
    "प्याला": Unit.cup,
    "प्याली": Unit.cup,
    # Millilitre
    "ml": Unit.ml,
    "ml.": Unit.ml,
    "milliliter": Unit.ml,
    "milliliters": Unit.ml,
    "millilitre": Unit.ml,
    "millilitres": Unit.ml,
    "mili": Unit.ml,
    "मि.ली.": Unit.ml,
    "मि.ली": Unit.ml,
    "मिली": Unit.ml,
    "मिलीलीटर": Unit.ml,
    # Litre
    "l": Unit.l,
    "l.": Unit.l,
    "ltr": Unit.l,
    "ltrs": Unit.l,
    "liter": Unit.l,
    "liters": Unit.l,
    "litre": Unit.l,
    "litres": Unit.l,
    "लीटर": Unit.l,
    # Gram
    "g": Unit.g,
    "g.": Unit.g,
    "gm": Unit.g,
    "gms": Unit.g,
    "gram": Unit.g,
    "grams": Unit.g,
    "gramme": Unit.g,
    "grammes": Unit.g,
    "ग्राम": Unit.g,
    # Kilogram
    "kg": Unit.kg,
    "kg.": Unit.kg,
    "kgs": Unit.kg,
    "kilo": Unit.kg,
    "kilos": Unit.kg,
    "kilogram": Unit.kg,
    "kilograms": Unit.kg,
    "किलो": Unit.kg,
    "किलोग्राम": Unit.kg,
    "किग्रा": Unit.kg,
    # Piece
    "piece": Unit.piece,
    "pieces": Unit.piece,
    "pc": Unit.piece,
    "pcs": Unit.piece,
    "dana": Unit.piece,
    "dane": Unit.piece,
    "tukda": Unit.piece,
    "tukde": Unit.piece,
    "nag": Unit.piece,
    "kali": Unit.piece,
    "kaliyan": Unit.piece,
    "पीस": Unit.piece,
    "दाना": Unit.piece,
    "दाने": Unit.piece,
    "टुकड़ा": Unit.piece,
    "टुकड़े": Unit.piece,
    # Pinch
    "pinch": Unit.pinch,
    "pinches": Unit.pinch,
    "chutki": Unit.pinch,
    "chutki bhar": Unit.pinch,
    "चुटकी": Unit.pinch,
    "चुटकी भर": Unit.pinch,
    # Handful
    "handful": Unit.handful,
    "handfuls": Unit.handful,
    "mutthi": Unit.handful,
    "ek mutthi": Unit.handful,
    "mutthi bhar": Unit.handful,
    "मुट्ठी": Unit.handful,
    "मुट्ठी भर": Unit.handful,
    # To taste
    "to_taste": Unit.to_taste,
    "to taste": Unit.to_taste,
    "swadanusar": Unit.to_taste,
    "swad anusaar": Unit.to_taste,
    "swad anusar": Unit.to_taste,
    "as needed": Unit.to_taste,
    "as required": Unit.to_taste,
    "स्वादानुसार": Unit.to_taste,
    # Other
    "other": Unit.other,
}

_SPACE_RE = re.compile(r"\s+")
_NUMERIC_RE = re.compile(r"^\d+(?:\.\d+)?$")
_MIXED_FRACTION_RE = re.compile(r"^(\d+)\s+(\d+)\s*/\s*(\d+)$")
_FRACTION_RE = re.compile(r"^(\d+)\s*/\s*(\d+)$")


def _normalize_whitespace(text: str) -> str:
    return _SPACE_RE.sub(" ", text.strip().lower())


def parse_hindi_number(text: str) -> float | None:
    """Parse a Hindi/Hinglish/Devanagari number word or simple numeric string."""
    cleaned = _normalize_whitespace(text)
    if not cleaned:
        return None

    if cleaned in HINDI_NUMBERS:
        return HINDI_NUMBERS[cleaned]

    if _NUMERIC_RE.match(cleaned):
        return float(cleaned)

    mixed = _MIXED_FRACTION_RE.match(cleaned)
    if mixed:
        whole, num, den = (int(g) for g in mixed.groups())
        if den != 0:
            return whole + (num / den)

    frac = _FRACTION_RE.match(cleaned)
    if frac:
        num, den = (int(g) for g in frac.groups())
        if den != 0:
            return num / den

    return None


def normalize_unit_alias(raw: str) -> tuple[Unit, bool]:
    """Map a unit string/alias to ``(Unit, is_approx_alias)``.

    Returns ``(Unit.other, False)`` when no known alias matches.
    """
    cleaned = _normalize_whitespace(raw)
    unit = UNIT_ALIASES.get(cleaned, Unit.other)
    is_approx = cleaned in APPROX_UNIT_ALIASES
    return unit, is_approx


def find_vague_phrases(text: str) -> list[str]:
    """Return all unique vague phrases matched in ``text`` (longest-first order)."""
    cleaned = _normalize_whitespace(text)
    if not cleaned:
        return []

    matches: list[str] = []
    # Mask already-matched spans so substrings like "thoda" do not duplicate "thoda sa".
    masked = cleaned
    for phrase in VAGUE_PHRASES:
        escaped = re.escape(phrase)
        # Use word boundaries only when the phrase starts/ends with ASCII word chars.
        prefix = r"\b" if phrase[0].isascii() and phrase[0].isalnum() else ""
        suffix = r"\b" if phrase[-1].isascii() and phrase[-1].isalnum() else ""
        pattern = re.compile(f"{prefix}{escaped}{suffix}")
        if pattern.search(masked):
            matches.append(phrase)
            masked = pattern.sub(" " * len(phrase), masked)
    return matches


def is_vague_phrase(text: str) -> bool:
    """Return True if ``text`` contains any known vague quantity phrase."""
    return bool(find_vague_phrases(text))
