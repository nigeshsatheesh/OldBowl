"""Uniform and stage-aligned frame sampling utilities via FFmpeg (T-08, T-34)."""

from __future__ import annotations

import logging
import subprocess
from pathlib import Path
from typing import Any

from app.models.recipe import Qualifier

from .video import get_media_duration

logger = logging.getLogger(__name__)

MAX_FRAMES = 8
_DEFAULT_MIN_GAP_S = 1.5
_NUMERIC_QUALIFIERS = frozenset({Qualifier.exact.value, Qualifier.approx.value})


def _clamp_frame_count(frame_count: int) -> int:
    if frame_count < 1:
        raise ValueError(f"frame_count must be >= 1, got {frame_count}.")
    return min(frame_count, MAX_FRAMES)


def format_frame_filename(t_s: float) -> str:
    """Format frame filename per ``backend-schema.md §4`` (``41.5 -> '41_5.jpg'``)."""
    rounded = round(float(t_s), 1)
    if rounded.is_integer():
        return f"{int(rounded)}_0.jpg"
    return f"{rounded:.1f}".replace(".", "_") + ".jpg"


def select_uniform_timestamps(duration_s: float, frame_count: int = 8) -> list[float]:
    """Return evenly spaced timestamps strictly inside ``(0, duration_s)``."""
    if duration_s <= 0:
        raise ValueError(f"duration_s must be positive, got {duration_s}.")
    count = _clamp_frame_count(frame_count)
    # Use midpoints of `count` equal segments so frames avoid black fade-in/out edges.
    step = duration_s / count
    return [round((idx + 0.5) * step, 1) for idx in range(count)]


def _is_numeric_ingredient(ingredient: dict[str, Any]) -> bool:
    qty = ingredient.get("quantity")
    if not isinstance(qty, dict):
        return False
    value = qty.get("value")
    raw_qualifier = qty.get("qualifier")
    qualifier = (
        raw_qualifier.value if isinstance(raw_qualifier, Qualifier) else str(raw_qualifier or "")
    )
    return value is not None and qualifier in _NUMERIC_QUALIFIERS


def _deduplicate_and_cap(
    candidates: list[tuple[float, int, str | None]],
    *,
    frame_count: int,
    min_gap_s: float,
) -> list[tuple[float, str | None]]:
    """Deduplicate nearby timestamps (keeping higher-priority candidates) and cap count.

    ``candidates`` entries are ``(timestamp_s, priority, stage)`` where lower
    ``priority`` means higher preference (0 = step midpoint, 1 = numeric ingredient).
    """
    # Select greedily by priority so step midpoints beat ingredient duplicates nearby.
    by_priority = sorted(candidates, key=lambda item: (item[1], item[0]))
    accepted: list[tuple[float, str | None]] = []

    for ts, _priority, stage in by_priority:
        if any(abs(ts - existing_ts) < min_gap_s for existing_ts, _ in accepted):
            continue
        accepted.append((ts, stage))

    accepted.sort(key=lambda item: item[0])

    if len(accepted) <= frame_count:
        return accepted

    # Down-sample evenly across the timeline while always preserving first and last.
    if frame_count == 1:
        return [accepted[len(accepted) // 2]]

    indices = [
        round(i * (len(accepted) - 1) / (frame_count - 1))
        for i in range(frame_count)
    ]
    return [accepted[i] for i in indices]


def select_stage_aligned_timestamps(
    steps: list[dict[str, Any]],
    ingredients: list[dict[str, Any]],
    *,
    frame_count: int = 8,
    min_gap_s: float = _DEFAULT_MIN_GAP_S,
    duration_s: float | None = None,
) -> list[tuple[float, str | None]]:
    """Select up to ``frame_count`` (max 8) ``(timestamp_s, stage)`` pairs.

    Prioritises:
      1. Step midpoints: ``start_s + 0.5 * (end_s - start_s)``
      2. Numeric ingredient timestamps: ``ingredient["timestamp_s"]``
    """
    cap = _clamp_frame_count(frame_count)
    candidates: list[tuple[float, int, str | None]] = []

    for step in steps:
        start_s = step.get("start_s")
        end_s = step.get("end_s")
        if start_s is None or end_s is None:
            continue
        start_f = float(start_s)
        end_f = float(end_s)
        if end_f < start_f:
            continue
        midpoint = start_f + 0.5 * (end_f - start_f)
        if duration_s is not None:
            midpoint = max(0.0, min(midpoint, duration_s))
        stage = step.get("stage")
        stage_val = stage.value if hasattr(stage, "value") else (str(stage) if stage else None)
        candidates.append((round(midpoint, 1), 0, stage_val))

    for ing in ingredients:
        if not _is_numeric_ingredient(ing):
            continue
        ts = ing.get("timestamp_s")
        if ts is None:
            continue
        ts_f = float(ts)
        if duration_s is not None:
            ts_f = max(0.0, min(ts_f, duration_s))
        candidates.append((round(ts_f, 1), 1, None))

    if not candidates:
        if duration_s is not None and duration_s > 0:
            return [(t, None) for t in select_uniform_timestamps(duration_s, cap)]
        return []

    return _deduplicate_and_cap(
        candidates,
        frame_count=cap,
        min_gap_s=max(0.0, min_gap_s),
    )


def _extract_frame(video_path: str, timestamp_s: float, out_path: Path) -> None:
    """Extract a single JPEG frame scaled to width 768 px using FFmpeg."""
    cmd = [
        "ffmpeg",
        "-y",
        "-ss",
        f"{timestamp_s:.2f}",
        "-i",
        str(video_path),
        "-frames:v",
        "1",
        "-vf",
        "scale=768:-1",
        str(out_path),
    ]
    subprocess.run(cmd, check=True, capture_output=True, text=True)


def sample_uniform_frames(
    video_path: str,
    out_dir: str,
    frame_count: int = 8,
) -> list[dict[str, Any]]:
    """Sample evenly spaced frames across ``video_path`` into ``out_dir``."""
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    duration_s = get_media_duration(video_path)
    timestamps = select_uniform_timestamps(duration_s, frame_count)

    frames: list[dict[str, Any]] = []
    for t_s in timestamps:
        filename = format_frame_filename(t_s)
        frame_path = out / filename
        _extract_frame(video_path, t_s, frame_path)
        frames.append(
            {
                "t_s": t_s,
                "path": str(frame_path),
                "filename": filename,
                "stage": None,
            }
        )

    logger.info("uniform_frames_sampled video=%s count=%d", video_path, len(frames))
    return frames


def sample_stage_aligned_frames(
    video_path: str,
    out_dir: str,
    steps: list[dict[str, Any]],
    ingredients: list[dict[str, Any]],
    frame_count: int = 8,
    min_gap_s: float = _DEFAULT_MIN_GAP_S,
) -> list[dict[str, Any]]:
    """Sample stage-aligned frames (step midpoints + numeric ingredient timestamps).

    Deduplicates timestamps closer than ``min_gap_s`` seconds, caps at
    ``min(frame_count, 8)``, and extracts each frame with ``scale=768:-1``.
    """
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    selected = select_stage_aligned_timestamps(
        steps,
        ingredients,
        frame_count=frame_count,
        min_gap_s=min_gap_s,
    )
    if not selected:
        logger.warning(
            "stage_aligned_no_timestamps video=%s; falling back to uniform sampling",
            video_path,
        )
        return sample_uniform_frames(video_path, out_dir, frame_count=frame_count)

    frames: list[dict[str, Any]] = []
    for t_s, stage in selected:
        filename = format_frame_filename(t_s)
        frame_path = out / filename
        _extract_frame(video_path, t_s, frame_path)
        frames.append(
            {
                "t_s": t_s,
                "path": str(frame_path),
                "filename": filename,
                "stage": stage,
            }
        )

    logger.info("stage_aligned_frames_sampled video=%s count=%d", video_path, len(frames))
    return frames
