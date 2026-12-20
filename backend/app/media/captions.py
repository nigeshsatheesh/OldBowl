"""WebVTT caption generation from transcript segments for EN and HI (T-35)."""

from __future__ import annotations

from pathlib import Path
from typing import Any, Literal, Sequence

from app.models.recipe import Transcript, TranscriptSegment


def format_vtt_timestamp(seconds: float) -> str:
    """Format a non-negative time in seconds as ``HH:MM:SS.mmm`` for WebVTT."""
    clamped = max(0.0, float(seconds))
    total_ms = int(round(clamped * 1000))
    hours, rem = divmod(total_ms, 3_600_000)
    minutes, rem = divmod(rem, 60_000)
    secs, ms = divmod(rem, 1000)
    return f"{hours:02d}:{minutes:02d}:{secs:02d}.{ms:03d}"


def _extract_segment_text(seg: TranscriptSegment | dict[str, Any], lang: Literal["en", "hi"]) -> str:
    if isinstance(seg, TranscriptSegment):
        translations = seg.translations
        translated = getattr(translations, lang, None) if translations is not None else None
        raw_text = seg.text
    else:
        translations = seg.get("translations")
        translated = translations.get(lang) if isinstance(translations, dict) else None
        raw_text = seg.get("text", "")

    chosen = translated if (isinstance(translated, str) and translated.strip()) else raw_text
    return str(chosen).strip()


def _extract_segment_times(seg: TranscriptSegment | dict[str, Any]) -> tuple[float, float]:
    if isinstance(seg, TranscriptSegment):
        start_s, end_s = seg.start_s, seg.end_s
    else:
        start_s, end_s = float(seg["start_s"]), float(seg["end_s"])
    if end_s < start_s:
        end_s = start_s
    return start_s, end_s


def segments_to_vtt(
    segments: Sequence[TranscriptSegment | dict[str, Any]],
    lang: Literal["en", "hi"] = "en",
) -> str:
    """Convert ``transcript.segments[]`` into a valid WebVTT string for ``lang``."""
    if lang not in ("en", "hi"):
        raise ValueError(f"Unsupported caption language '{lang}'. Expected 'en' or 'hi'.")

    blocks: list[str] = ["WEBVTT"]
    for idx, seg in enumerate(segments, start=1):
        start_s, end_s = _extract_segment_times(seg)
        text = _extract_segment_text(seg, lang)
        if not text:
            continue
        seg_id = seg.id if isinstance(seg, TranscriptSegment) else seg.get("id")
        cue_header = str(seg_id) if seg_id else str(idx)
        blocks.append(
            f"{cue_header}\n"
            f"{format_vtt_timestamp(start_s)} --> {format_vtt_timestamp(end_s)}\n"
            f"{text}"
        )

    return "\n\n".join(blocks) + "\n"


def generate_captions(transcript: Transcript | dict[str, Any]) -> dict[str, str]:
    """Generate both English and Hindi WebVTT strings from a transcript."""
    if isinstance(transcript, Transcript):
        segments: Sequence[TranscriptSegment | dict[str, Any]] = transcript.segments
    else:
        segments = transcript.get("segments", [])

    return {
        "en": segments_to_vtt(segments, lang="en"),
        "hi": segments_to_vtt(segments, lang="hi"),
    }


def write_captions(
    transcript: Transcript | dict[str, Any],
    out_dir: str | Path,
) -> dict[str, str]:
    """Write ``en.vtt`` and ``hi.vtt`` to ``out_dir`` and return their file paths."""
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    captions = generate_captions(transcript)
    paths: dict[str, str] = {}
    for lang, content in captions.items():
        path = out / f"{lang}.vtt"
        path.write_text(content, encoding="utf-8")
        paths[lang] = str(path)
    return paths
