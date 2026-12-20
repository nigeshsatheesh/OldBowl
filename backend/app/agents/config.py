"""Shared Amazon Bedrock model configuration for Old Bowl Strands agents."""

from __future__ import annotations

import os
from pathlib import Path

from dotenv import load_dotenv
from strands.models import BedrockModel

DEFAULT_TEMPERATURE = 0.2
_ENV_PATH = Path(__file__).resolve().parents[2] / ".env"


def _load_env() -> None:
    if _ENV_PATH.exists():
        load_dotenv(dotenv_path=_ENV_PATH)
    else:
        load_dotenv()


def get_bedrock_model(
    *,
    temperature: float = DEFAULT_TEMPERATURE,
    model_id: str | None = None,
    region_name: str | None = None,
) -> BedrockModel:
    """Load `.env` and return a configured Strands `BedrockModel`.

    Reads `BEDROCK_MODEL_ID` and `BEDROCK_REGION` from the environment
    (unless explicitly overridden by arguments) and defaults to
    `temperature=0.2` per `technical-requirement.md §7`.
    """
    _load_env()

    resolved_model_id = model_id or os.getenv("BEDROCK_MODEL_ID")
    resolved_region = region_name or os.getenv("BEDROCK_REGION")

    if not resolved_model_id:
        raise ValueError(
            "BEDROCK_MODEL_ID is not set. Add it to backend/.env or the environment."
        )
    if not resolved_region:
        raise ValueError(
            "BEDROCK_REGION is not set. Add it to backend/.env or the environment."
        )

    return BedrockModel(
        model_id=resolved_model_id,
        region_name=resolved_region,
        temperature=temperature,
    )
