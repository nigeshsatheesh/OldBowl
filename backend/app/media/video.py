"""Video audio extraction and media duration utilities via FFmpeg/FFprobe (T-08)."""

from __future__ import annotations

import logging
import subprocess
from pathlib import Path

logger = logging.getLogger(__name__)


def extract_audio(video_path: str, out_path: str) -> str:
    """Extract a 16 kHz mono WAV audio track from a video file using FFmpeg."""
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)

    cmd = [
        "ffmpeg",
        "-y",
        "-i",
        str(video_path),
        "-vn",
        "-ac",
        "1",
        "-ar",
        "16000",
        str(out),
    ]
    subprocess.run(cmd, check=True, capture_output=True, text=True)
    logger.info("video_audio_extracted video=%s output=%s", video_path, out)
    return str(out)


def get_media_duration(media_path: str) -> float:
    """Return media duration in seconds using ``ffprobe``."""
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-show_entries",
        "format=duration",
        "-of",
        "default=noprint_wrappers=1:nokey=1",
        str(media_path),
    ]
    result = subprocess.run(cmd, check=True, capture_output=True, text=True)
    duration_text = result.stdout.strip()
    if not duration_text:
        raise ValueError(f"Could not determine duration for media: {media_path}")
    return float(duration_text)
