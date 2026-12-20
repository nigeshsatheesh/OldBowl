
"""Public exports for Old Bowl AI and Strands agents."""

from __future__ import annotations

from typing import Any

# Shared configuration
from .config import (
    DEFAULT_TEMPERATURE,
    AgentSettings,
    build_bedrock_model,
    get_bedrock_model,
    load_agent_settings,
)

# Existing recipe extraction pipeline
from .extraction import ExtractedRecipe, extract_recipe
from .pipeline import run_recipe_agents
from .translator import HindiTranslationBundle, translate_recipe_to_hindi
from .uncertainty import UncertaintyList, detect_uncertainties
from .vision import (
    MAX_FRAME_COUNT,
    MISMATCH_THRESHOLD,
    VisionAgentOutput,
    VisionVerificationResult,
    verify_video_frames,
)

# Cooking chat agents
from .chat import AgentFactory, CookingChatAgent
from .contracts import (
    ChatMessage,
    ChatReply,
    CustomiseChange,
    CustomiseResult,
    Ingredient,
    LocalizedText,
    PhotoFeedback,
    Qualifier,
    Quantity,
    QuantitySource,
    Recipe,
    ScaledIngredient,
    ScaleResult,
    Step,
    SubstitutionOption,
    SubstitutionResult,
    Unit,
    UserPreferences,
)
from .substitutions import SubstitutionAgent
from .taste import TasteAgent
from .tools import ChatToolContext, PhotoCheckerFn, ScalerFn, build_chat_tools


def create_cooking_chat_agent(
    *,
    model: Any = None,
    settings: AgentSettings | None = None,
    scaler_fn: ScalerFn | None = None,
    photo_checker_fn: PhotoCheckerFn | None = None,
    agent_factory: AgentFactory | None = None,
) -> CookingChatAgent:
    """Create a cooking chat agent with taste and substitution delegates."""
    resolved_settings = settings or load_agent_settings()
    shared_model = model

    if shared_model is None and resolved_settings.bedrock_model_id:
        shared_model = build_bedrock_model(resolved_settings)

    taste_agent = TasteAgent(
        model=shared_model,
        settings=resolved_settings,
        scaler_fn=scaler_fn,
        agent_factory=agent_factory,
    )

    substitution_agent = SubstitutionAgent(
        model=shared_model,
        settings=resolved_settings,
        agent_factory=agent_factory,
    )

    return CookingChatAgent(
        model=shared_model,
        settings=resolved_settings,
        scaler_fn=scaler_fn,
        substitution_fn=substitution_agent.as_delegate(),
        taste_fn=taste_agent.as_delegate(),
        photo_checker_fn=photo_checker_fn,
        agent_factory=agent_factory,
    )


__all__ = [
    # Configuration
    "DEFAULT_TEMPERATURE",
    "AgentSettings",
    "build_bedrock_model",
    "get_bedrock_model",
    "load_agent_settings",

    # Existing AI pipeline
    "ExtractedRecipe",
    "HindiTranslationBundle",
    "MAX_FRAME_COUNT",
    "MISMATCH_THRESHOLD",
    "UncertaintyList",
    "VisionAgentOutput",
    "VisionVerificationResult",
    "detect_uncertainties",
    "extract_recipe",
    "run_recipe_agents",
    "translate_recipe_to_hindi",
    "verify_video_frames",

    # Cooking chat
    "AgentFactory",
    "CookingChatAgent",
    "ChatMessage",
    "ChatReply",
    "ChatToolContext",
    "CustomiseChange",
    "CustomiseResult",
    "Ingredient",
    "LocalizedText",
    "PhotoFeedback",
    "Qualifier",
    "Quantity",
    "QuantitySource",
    "Recipe",
    "ScaledIngredient",
    "ScaleResult",
    "Step",
    "SubstitutionAgent",
    "SubstitutionOption",
    "SubstitutionResult",
    "TasteAgent",
    "Unit",
    "UserPreferences",
    "build_chat_tools",
    "create_cooking_chat_agent",
]
