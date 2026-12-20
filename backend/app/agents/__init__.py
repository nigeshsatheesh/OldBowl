"""Old Bowl AI Agents package (Strands Agents SDK + Amazon Bedrock)."""

from __future__ import annotations

from typing import Any

from .chat import AgentFactory, CookingChatAgent
from .config import AgentSettings, build_bedrock_model, load_agent_settings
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
    """Create a ``CookingChatAgent`` wired with ``TasteAgent`` and ``SubstitutionAgent``.

    Shares one resolved ``BedrockModel`` (when configured) across all three
    agents per ``technical-requirement.md §7``.
    """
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
    "AgentSettings",
    "ChatMessage",
    "ChatReply",
    "ChatToolContext",
    "CookingChatAgent",
    "CustomiseChange",
    "CustomiseResult",
    "Ingredient",
    "LocalizedText",
    "PhotoFeedback",
    "Qualifier",
    "Quantity",
    "QuantitySource",
    "Recipe",
    "ScaleResult",
    "ScaledIngredient",
    "Step",
    "SubstitutionAgent",
    "SubstitutionOption",
    "SubstitutionResult",
    "TasteAgent",
    "Unit",
    "UserPreferences",
    "build_bedrock_model",
    "build_chat_tools",
    "create_cooking_chat_agent",
    "load_agent_settings",
]
