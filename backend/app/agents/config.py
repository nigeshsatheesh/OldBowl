
"""Shared configuration and Bedrock model factory for Old Bowl agents."""

from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv
from strands.models import BedrockModel

DEFAULT_TEMPERATURE = 0.2
DEFAULT_BEDROCK_TEMPERATURE = DEFAULT_TEMPERATURE
DEFAULT_AWS_REGION = "ap-south-1"
DEFAULT_AGENT_TIMEOUT_S = 45.0
MAX_BEDROCK_TEMPERATURE = 0.3

_ENV_PATH = Path(__file__).resolve().parents[2] / ".env"


def _load_env() -> None:
    """Load backend environment variables."""
    if _ENV_PATH.exists():
        load_dotenv(dotenv_path=_ENV_PATH)
    else:
        load_dotenv()


@dataclass(frozen=True)
class AgentSettings:
    """Resolved runtime configuration for Strands agents."""

    aws_region: str
    bedrock_region: str
    bedrock_model_id: str | None
    temperature: float = DEFAULT_BEDROCK_TEMPERATURE
    timeout_s: float = DEFAULT_AGENT_TIMEOUT_S
    max_retries: int = 1
    max_tokens: int = 2048


def _get_backend_setting(name: str) -> str | None:
    """Read settings from the backend configuration when available."""
    for module_path in ("app.core.config", "backend.app.core.config"):
        try:
            module = __import__(module_path, fromlist=["settings"])
        except ImportError:
            continue

        settings = getattr(module, "settings", None)

        if settings is not None:
            value = getattr(settings, name, None)
            if value:
                return str(value)

        value = getattr(module, name, None)
        if value:
            return str(value)

    return None


def load_agent_settings(
    *,
    temperature: float = DEFAULT_BEDROCK_TEMPERATURE,
    timeout_s: float = DEFAULT_AGENT_TIMEOUT_S,
    max_retries: int = 1,
) -> AgentSettings:
    """Load settings from backend configuration or environment variables."""
    _load_env()

    aws_region = (
        os.getenv("AWS_REGION")
        or _get_backend_setting("AWS_REGION")
        or DEFAULT_AWS_REGION
    )

    bedrock_region = (
        os.getenv("BEDROCK_REGION")
        or _get_backend_setting("BEDROCK_REGION")
        or aws_region
    )

    bedrock_model_id = (
        os.getenv("BEDROCK_MODEL_ID")
        or _get_backend_setting("BEDROCK_MODEL_ID")
        or None
    )

    clamped_temp = min(
        max(float(temperature), 0.0),
        MAX_BEDROCK_TEMPERATURE,
    )

    return AgentSettings(
        aws_region=aws_region,
        bedrock_region=bedrock_region,
        bedrock_model_id=bedrock_model_id,
        temperature=clamped_temp,
        timeout_s=float(timeout_s),
        max_retries=int(max_retries),
    )


def get_bedrock_model(
    *,
    temperature: float = DEFAULT_TEMPERATURE,
    model_id: str | None = None,
    region_name: str | None = None,
) -> BedrockModel:
    """Create a Bedrock model using the existing pipeline interface."""
    _load_env()

    resolved_model_id = model_id or os.getenv("BEDROCK_MODEL_ID")
    resolved_region = region_name or os.getenv("BEDROCK_REGION")

    if not resolved_model_id:
        raise ValueError(
            "BEDROCK_MODEL_ID is not set. "
            "Add it to backend/.env or the environment."
        )

    if not resolved_region:
        raise ValueError(
            "BEDROCK_REGION is not set. "
            "Add it to backend/.env or the environment."
        )

    return BedrockModel(
        model_id=resolved_model_id,
        region_name=resolved_region,
        temperature=temperature,
    )


def build_bedrock_model(
    settings: AgentSettings | None = None,
) -> BedrockModel:
    """Create a Bedrock model using the new cooking-chat interface."""
    resolved = settings or load_agent_settings()

    if not resolved.bedrock_model_id:
        raise ValueError(
            "BEDROCK_MODEL_ID is not set. Configure it in backend/.env "
            "or your environment before calling live Amazon Bedrock agents."
        )

    return BedrockModel(
        model_id=resolved.bedrock_model_id,
        region_name=resolved.bedrock_region,
        temperature=resolved.temperature,
        max_tokens=resolved.max_tokens,
    )
