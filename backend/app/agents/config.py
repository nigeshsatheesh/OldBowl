"""Shared configuration and Bedrock model factory for Old Bowl agents.

Reads settings from ``app.core.config`` when the backend package is merged,
falling back directly to environment variables so this package runs standalone.
Never hard-codes AWS credentials or model secrets.
"""

from __future__ import annotations

import os
from dataclasses import dataclass

from strands.models import BedrockModel

DEFAULT_AWS_REGION = "ap-south-1"
DEFAULT_BEDROCK_TEMPERATURE = 0.2
DEFAULT_AGENT_TIMEOUT_S = 45.0
MAX_BEDROCK_TEMPERATURE = 0.3


@dataclass(frozen=True)
class AgentSettings:
    """Resolved runtime configuration for Strands + Amazon Bedrock agents."""

    aws_region: str
    bedrock_region: str
    bedrock_model_id: str | None
    temperature: float = DEFAULT_BEDROCK_TEMPERATURE
    timeout_s: float = DEFAULT_AGENT_TIMEOUT_S
    max_retries: int = 1
    max_tokens: int = 2048


def _get_backend_setting(name: str) -> str | None:
    """Read an attribute from backend ``app.core.config.settings`` if available."""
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
    """Load agent settings from backend config or environment variables.

    Technical requirement §7 requires ``temperature <= 0.3`` for all agents.
    """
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
    clamped_temp = min(max(float(temperature), 0.0), MAX_BEDROCK_TEMPERATURE)
    return AgentSettings(
        aws_region=aws_region,
        bedrock_region=bedrock_region,
        bedrock_model_id=bedrock_model_id,
        temperature=clamped_temp,
        timeout_s=float(timeout_s),
        max_retries=int(max_retries),
    )


def build_bedrock_model(settings: AgentSettings | None = None) -> BedrockModel:
    """Construct a ``BedrockModel`` using ambient AWS credentials only.

    AWS credentials are resolved by boto3's standard credential chain
    (instance role, environment, or AWS profile). No secrets are stored in code.
    """
    resolved = settings or load_agent_settings()
    if not resolved.bedrock_model_id:
        raise ValueError(
            "BEDROCK_MODEL_ID is not set. Configure it in backend/.env or your "
            "environment before calling live Amazon Bedrock agents."
        )
    return BedrockModel(
        model_id=resolved.bedrock_model_id,
        region_name=resolved.bedrock_region,
        temperature=resolved.temperature,
        max_tokens=resolved.max_tokens,
    )
