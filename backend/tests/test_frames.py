"""Unit tests for app.media.frames timestamp selection and FFmpeg args (T-08, T-34)."""

from __future__ import annotations

from pathlib import Path
from unittest.mock import patch

import pytest

from app.media.frames import (
    format_frame_filename,
    sample_stage_aligned_frames,
    select_stage_aligned_timestamps,
    select_uniform_timestamps,
)


def test_format_frame_filename() -> None:
    assert format_frame_filename(41.5) == "41_5.jpg"
    assert format_frame_filename(10.0) == "10_0.jpg"
    assert format_frame_filename(2.44) == "2_4.jpg"


def test_select_uniform_timestamps_even_and_capped() -> None:
    ts = select_uniform_timestamps(100.0, frame_count=4)
    assert ts == [12.5, 37.5, 62.5, 87.5]

    capped = select_uniform_timestamps(160.0, frame_count=20)
    assert len(capped) == 8
    assert all(0.0 < t < 160.0 for t in capped)


def test_stage_aligned_picks_step_midpoints_and_numeric_ingredients() -> None:
    steps = [
        {"id": "step_1", "start_s": 2.0, "end_s": 8.0, "stage": "prep"},      # mid 5.0
        {"id": "step_2", "start_s": 18.0, "end_s": 34.0, "stage": "saute"},   # mid 26.0
        {"id": "step_3", "start_s": 124.0, "end_s": 134.0, "stage": "finish"},  # mid 129.0
    ]
    ingredients = [
        # Numeric, far from step midpoints -> included
        {
            "id": "ing_1",
            "timestamp_s": 40.0,
            "quantity": {"value": 1.0, "unit": "l", "qualifier": "exact"},
        },
        # Numeric, very close to step_1 midpoint (5.0 vs 5.5) -> deduplicated
        {
            "id": "ing_2",
            "timestamp_s": 5.5,
            "quantity": {"value": 1.0, "unit": "kg", "qualifier": "exact"},
        },
        # Vague ingredient -> ignored
        {
            "id": "ing_3",
            "timestamp_s": 75.0,
            "quantity": {"value": None, "unit": "to_taste", "qualifier": "vague"},
        },
        # Missing ingredient -> ignored
        {
            "id": "ing_4",
            "timestamp_s": 88.0,
            "quantity": {"value": None, "unit": "other", "qualifier": "missing"},
        },
    ]

    selected = select_stage_aligned_timestamps(steps, ingredients, frame_count=8, min_gap_s=1.5)
    assert selected == [
        (5.0, "prep"),
        (26.0, "saute"),
        (40.0, None),
        (129.0, "finish"),
    ]


def test_stage_aligned_caps_at_max_eight_frames() -> None:
    steps = [
        {"id": f"step_{i}", "start_s": i * 10.0, "end_s": i * 10.0 + 6.0, "stage": "saute"}
        for i in range(12)
    ]
    selected = select_stage_aligned_timestamps(steps, [], frame_count=12)
    assert len(selected) == 8
    # Sorted ascending
    timestamps = [t for t, _ in selected]
    assert timestamps == sorted(timestamps)
    # Preserves first and last candidate
    assert timestamps[0] == pytest.approx(3.0)
    assert timestamps[-1] == pytest.approx(113.0)


def test_sample_stage_aligned_frames_uses_scale_768_filter(tmp_path: Path) -> None:
    steps = [{"id": "step_1", "start_s": 10.0, "end_s": 20.0, "stage": "saute"}]
    ingredients = [
        {
            "id": "ing_1",
            "timestamp_s": 30.0,
            "quantity": {"value": 3.0, "unit": "tbsp", "qualifier": "exact"},
        }
    ]

    with patch("app.media.frames.subprocess.run") as mock_run:
        frames = sample_stage_aligned_frames(
            "demo.mp4",
            str(tmp_path),
            steps,
            ingredients,
            frame_count=8,
        )

    assert len(frames) == 2
    assert frames[0]["t_s"] == pytest.approx(15.0)
    assert frames[0]["stage"] == "saute"
    assert frames[1]["t_s"] == pytest.approx(30.0)
    assert mock_run.call_count == 2
    for call in mock_run.call_args_list:
        cmd = call.args[0]
        assert "ffmpeg" in cmd[0]
        assert "-vf" in cmd
        assert "scale=768:-1" in cmd
