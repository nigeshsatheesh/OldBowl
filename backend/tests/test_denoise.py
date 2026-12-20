"""Unit tests for app.media.denoise fallback behavior (T-07)."""

from __future__ import annotations

import logging
import subprocess
from pathlib import Path
from unittest.mock import patch

from app.media.denoise import LOUDNORM_FILTER, build_denoise_command, denoise


def test_build_denoise_command_with_and_without_rnnoise() -> None:
    cmd_full = build_denoise_command("in.m4a", "out.wav", use_rnnoise=True)
    assert cmd_full[:2] == ["ffmpeg", "-y"]
    assert "-ac" in cmd_full and "1" in cmd_full
    assert "-ar" in cmd_full and "16000" in cmd_full
    af_idx = cmd_full.index("-af") + 1
    assert "highpass=f=80" in cmd_full[af_idx]
    assert "arnndn=m=" in cmd_full[af_idx]
    assert LOUDNORM_FILTER in cmd_full[af_idx]

    cmd_norm = build_denoise_command("in.m4a", "out.wav", use_rnnoise=False)
    af_idx_norm = cmd_norm.index("-af") + 1
    assert cmd_norm[af_idx_norm] == LOUDNORM_FILTER


def test_denoise_falls_back_when_env_disabled(tmp_path: Path, monkeypatch, caplog) -> None:
    monkeypatch.setenv("DENOISE_ENABLED", "false")
    out_wav = tmp_path / "clean.wav"
    model = tmp_path / "model.rnnn"
    model.write_bytes(b"fake")

    with patch("app.media.denoise.subprocess.run") as mock_run:
        with caplog.at_level(logging.WARNING):
            result = denoise("raw.m4a", str(out_wav), model_path=model)

    assert result == str(out_wav)
    assert mock_run.call_count == 1
    cmd = mock_run.call_args.args[0]
    assert cmd[cmd.index("-af") + 1] == LOUDNORM_FILTER
    assert any("DENOISE_ENABLED" in rec.message for rec in caplog.records)


def test_denoise_falls_back_when_model_missing(tmp_path: Path, monkeypatch, caplog) -> None:
    monkeypatch.setenv("DENOISE_ENABLED", "true")
    out_wav = tmp_path / "clean.wav"
    missing_model = tmp_path / "missing.rnnn"

    with patch("app.media.denoise.subprocess.run") as mock_run:
        with caplog.at_level(logging.WARNING):
            result = denoise("raw.m4a", str(out_wav), model_path=missing_model)

    assert result == str(out_wav)
    assert mock_run.call_count == 1
    cmd = mock_run.call_args.args[0]
    assert cmd[cmd.index("-af") + 1] == LOUDNORM_FILTER
    assert any("denoise_model_missing" in rec.message for rec in caplog.records)


def test_denoise_falls_back_when_arnndn_fails(tmp_path: Path, monkeypatch, caplog) -> None:
    monkeypatch.setenv("DENOISE_ENABLED", "true")
    out_wav = tmp_path / "clean.wav"
    model = tmp_path / "model.rnnn"
    model.write_bytes(b"fake")

    side_effects = [
        subprocess.CalledProcessError(1, "ffmpeg", stderr="No such filter: 'arnndn'"),
        subprocess.CompletedProcess(args=["ffmpeg"], returncode=0, stdout="", stderr=""),
    ]
    with patch("app.media.denoise.subprocess.run", side_effect=side_effects) as mock_run:
        with caplog.at_level(logging.WARNING):
            result = denoise("raw.m4a", str(out_wav), model_path=model)

    assert result == str(out_wav)
    assert mock_run.call_count == 2
    first_cmd = mock_run.call_args_list[0].args[0]
    second_cmd = mock_run.call_args_list[1].args[0]
    assert "arnndn=" in first_cmd[first_cmd.index("-af") + 1]
    assert second_cmd[second_cmd.index("-af") + 1] == LOUDNORM_FILTER
    assert any("denoise_arnndn_failed" in rec.message for rec in caplog.records)
