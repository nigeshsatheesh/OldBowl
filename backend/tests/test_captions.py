"""Unit tests for app.media.captions (T-35)."""

from __future__ import annotations

from pathlib import Path

import pytest

from app.media.captions import (
    format_vtt_timestamp,
    generate_captions,
    segments_to_vtt,
    write_captions,
)
from app.models.recipe import LocalizedText, Recipe, TranscriptSegment

REPO_ROOT = Path(__file__).resolve().parents[2]
OUTPUT_RECIPE_PATH = REPO_ROOT / "fixtures" / "output_recipe.json"


@pytest.mark.parametrize(
    ("seconds", "expected"),
    [
        (0.0, "00:00:00.000"),
        (2.4, "00:00:02.400"),
        (65.125, "00:01:05.125"),
        (3723.5, "01:02:03.500"),
        (-1.0, "00:00:00.000"),
    ],
)
def test_format_vtt_timestamp(seconds: float, expected: str) -> None:
    assert format_vtt_timestamp(seconds) == expected


def test_segments_to_vtt_generates_valid_en_and_hi() -> None:
    segments = [
        TranscriptSegment(
            id="seg_1",
            start_s=2.4,
            end_s=7.8,
            text="Sabse pehle ek kilo gajar kaddukas kar lo.",
            confidence=0.94,
            translations=LocalizedText(
                en="First, grate one kilo of carrots.",
                hi="सबसे पहले एक किलो गाजर कद्दूकस कर लो।",
            ),
        ),
        TranscriptSegment(
            id="seg_2",
            start_s=10.5,
            end_s=15.8,
            text="Kadhai mein teen chammach ghee garam karo.",
            confidence=0.92,
            translations=None,
        ),
    ]

    vtt_en = segments_to_vtt(segments, lang="en")
    assert vtt_en.startswith("WEBVTT\n\n")
    assert "00:00:02.400 --> 00:00:07.800" in vtt_en
    assert "First, grate one kilo of carrots." in vtt_en
    # Falls back to raw text when translation is missing.
    assert "Kadhai mein teen chammach ghee garam karo." in vtt_en

    vtt_hi = segments_to_vtt(segments, lang="hi")
    assert vtt_hi.startswith("WEBVTT\n\n")
    assert "सबसे पहले एक किलो गाजर कद्दूकस कर लो।" in vtt_hi


def test_generate_and_write_captions_from_fixture(tmp_path: Path) -> None:
    recipe = Recipe.model_validate_json(OUTPUT_RECIPE_PATH.read_text(encoding="utf-8"))
    assert recipe.transcript is not None

    captions = generate_captions(recipe.transcript)
    assert set(captions.keys()) == {"en", "hi"}
    assert captions["en"].startswith("WEBVTT")
    assert captions["hi"].startswith("WEBVTT")
    assert captions["en"].count("-->") == len(recipe.transcript.segments)
    assert captions["hi"].count("-->") == len(recipe.transcript.segments)

    written = write_captions(recipe.transcript, tmp_path)
    assert Path(written["en"]).read_text(encoding="utf-8") == captions["en"]
    assert Path(written["hi"]).read_text(encoding="utf-8") == captions["hi"]


def test_invalid_language_raises() -> None:
    with pytest.raises(ValueError):
        segments_to_vtt([], lang="fr")  # type: ignore[arg-type]
