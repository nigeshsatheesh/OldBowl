"""Audio normalisation and RNNoise denoising via FFmpeg (T-07)."""

from __future__ import annotations

import logging
import os
import subprocess
from pathlib import Path

logger = logging.getLogger(__name__)

_BACKEND_DIR = Path(__file__).resolve().parents[2]
DEFAULT_RNNOISE_MODEL = "assets/rnnoise/model.rnnn"
LOUDNORM_FILTER = "loudnorm=I=-16:TP=-1.5:LRA=11"
_FALSY_VALUES = frozenset({"0", "false", "no", "off"})


def _is_denoise_enabled() -> bool:
    raw = os.getenv("DENOISE_ENABLED", "true").strip().lower()
    return raw not in _FALSY_VALUES


def _resolve_model_path(model_path: str | Path | None) -> tuple[str, Path]:
    """Return ``(ffmpeg_filter_path, absolute_path)`` for the RNNoise model."""
    if model_path is None:
        raw = DEFAULT_RNNOISE_MODEL
        candidate = Path(raw)
        abs_path = candidate if candidate.is_absolute() else (_BACKEND_DIR / candidate)
        return raw, abs_path

    candidate = Path(model_path)
    if candidate.is_absolute():
        return str(candidate), candidate
    return str(model_path), (_BACKEND_DIR / candidate)


def _escape_ffmpeg_filter_path(path_str: str) -> str:
    """Escape and quote a path for FFmpeg filter options on Windows/POSIX."""
    escaped = (
        path_str.replace("\\", "/")
        .replace(":", "\\:")
        .replace("'", "'\\''")
    )
    return f"'{escaped}'"


def build_denoise_command(
    in_path: str | Path,
    out_path: str | Path,
    *,
    use_rnnoise: bool = True,
    model_path: str | Path | None = None,
) -> list[str]:
    """Build the FFmpeg command for 16 kHz mono WAV denoising/normalisation."""
    if use_rnnoise:
        filter_ref, _ = _resolve_model_path(model_path)
        escaped_model = _escape_ffmpeg_filter_path(filter_ref)
        audio_filter = f"highpass=f=80,arnndn=m={escaped_model},{LOUDNORM_FILTER}"
    else:
        audio_filter = LOUDNORM_FILTER

    return [
        "ffmpeg",
        "-y",
        "-i",
        str(in_path),
        "-ac",
        "1",
        "-ar",
        "16000",
        "-af",
        audio_filter,
        str(out_path),
    ]


def denoise(
    in_path: str,
    out_path: str,
    *,
    model_path: str | Path | None = None,
) -> str:
    """Normalise and (when enabled & available) RNNoise-denoise audio to 16 kHz mono WAV.

    Checks ``DENOISE_ENABLED``; if disabled, if the RNNoise model file is missing,
    or if FFmpeg's ``arnndn`` filter fails, gracefully falls back to loudnorm-only
    normalisation and logs a warning instead of raising.
    """
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)

    enabled = _is_denoise_enabled()
    _, resolved_model = _resolve_model_path(model_path)
    model_exists = resolved_model.is_file()

    if enabled and model_exists:
        cmd = build_denoise_command(
            in_path,
            out,
            use_rnnoise=True,
            model_path=model_path,
        )
        try:
            subprocess.run(
                cmd,
                check=True,
                capture_output=True,
                text=True,
            )
            logger.info("denoise_complete mode=rnnoise output=%s", out)
            return str(out)
        except subprocess.CalledProcessError as exc:
            logger.warning(
                "denoise_arnndn_failed returncode=%s stderr=%s; falling back to loudnorm-only",
                exc.returncode,
                (exc.stderr or "").strip()[-500:],
            )
    elif not enabled:
        logger.warning(
            "denoise_disabled env=DENOISE_ENABLED; falling back to loudnorm-only"
        )
    else:
        logger.warning(
            "denoise_model_missing path=%s; falling back to loudnorm-only",
            resolved_model,
        )

    fallback_cmd = build_denoise_command(in_path, out, use_rnnoise=False)
    subprocess.run(
        fallback_cmd,
        check=True,
        capture_output=True,
        text=True,
    )
    logger.info("denoise_complete mode=loudnorm_only output=%s", out)
    return str(out)
