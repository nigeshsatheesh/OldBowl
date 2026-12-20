"""CookingChatAgent implementation using Strands Agents SDK + Amazon Bedrock.

Task: T-28 (Old Bowl — FR-13, FR-16).
"""

from __future__ import annotations

import uuid
from typing import Any, Callable, Sequence

from pydantic import BaseModel, Field
from strands import Agent

from .config import AgentSettings, build_bedrock_model, load_agent_settings
from .contracts import (
    ChatMessage,
    ChatReply,
    LanguageCode,
    LocalizedText,
    PhotoFeedback,
    Recipe,
    UserPreferences,
)
from .runtime import load_prompt, run_structured_with_reliability
from .tools import (
    ChatToolContext,
    ImageFormat,
    PhotoCheckerFn,
    ScalerFn,
    SubstitutionFn,
    TasteFn,
    build_chat_tools,
)

MAX_HISTORY_MESSAGES = 20


class ChatModelOutput(BaseModel):
    """LLM structured output subset (server owns ``session_id``/``message_id``)."""

    reply: LocalizedText
    quick_replies: list[LocalizedText] = Field(default_factory=list)
    photo_feedback: PhotoFeedback | None = None


AgentFactory = Callable[..., Any]


def _history_to_strands_messages(
    history: Sequence[ChatMessage] | None,
) -> list[dict[str, Any]]:
    """Convert persisted ``ChatMessage`` history into Strands message blocks."""
    if not history:
        return []
    recent = list(history)[-MAX_HISTORY_MESSAGES:]
    converted: list[dict[str, Any]] = []
    for msg in recent:
        text = (msg.text or "").strip()
        if not text:
            continue
        converted.append({"role": msg.role, "content": [{"text": text}]})
    return converted


def _build_turn_prompt(
    *,
    recipe: Recipe,
    message: str,
    language: LanguageCode,
    user_preferences: UserPreferences | None,
    has_photo: bool,
    validation_hint: str | None = None,
) -> str:
    """Construct the grounded user prompt for the current chat turn."""
    pref_summary = "None saved"
    if user_preferences is not None:
        parts = []
        if user_preferences.taste_text:
            parts.append(f"taste_text={user_preferences.taste_text!r}")
        if user_preferences.sweetness:
            parts.append(f"sweetness={user_preferences.sweetness}")
        if user_preferences.spice:
            parts.append(f"spice={user_preferences.spice}")
        if user_preferences.avoid:
            parts.append(f"avoid={user_preferences.avoid}")
        if parts:
            pref_summary = ", ".join(parts)

    photo_note = (
        "A dish photo is attached to this message. Call check_dish_photo(step_id) "
        "using the most relevant step ID before answering."
        if has_photo
        else "No dish photo is attached."
    )

    sections = [
        f"Open recipe: {recipe.title.en or recipe.id} (id: {recipe.id}, "
        f"status: {recipe.status.value}, base_servings: {recipe.base_servings}, "
        f"base_servings_assumed: {recipe.base_servings_assumed})",
        f"Requested language: {language} (populate both reply.en and reply.hi in Devanagari)",
        f"Saved user preferences: {pref_summary}",
        photo_note,
        f"User message: {message.strip()}",
    ]
    if validation_hint:
        sections.append(validation_hint)
    return "\n".join(sections)


def _safe_chat_fallback(language: LanguageCode) -> ChatModelOutput:
    """Return a safe bilingual response when Bedrock fails or output is invalid."""
    return ChatModelOutput(
        reply=LocalizedText(
            en=(
                "Sorry, I couldn't process that right now. Please try again in a "
                "moment, or check the recipe steps and cues directly."
            ),
            hi=(
                "माफ़ कीजिए, मैं अभी इसका जवाब तैयार नहीं कर सका। कृपया थोड़ी देर "
                "में फिर से कोशिश करें, या रेसिपी के चरण और संकेत सीधे देखें।"
            ),
        ),
        quick_replies=[
            LocalizedText(en="Show ingredients", hi="सामग्री दिखाएँ"),
            LocalizedText(en="Explain next step", hi="अगला चरण समझाएँ"),
        ],
        photo_feedback=None,
    )


def _next_message_id(history: Sequence[ChatMessage] | None) -> str:
    """Generate a unique assistant message ID compatible with schema examples."""
    if history:
        return f"msg_{len(history) + 2}"
    return f"msg_{uuid.uuid4().hex[:8]}"


class CookingChatAgent:
    """Interactive cooking assistant backed by Strands Agents SDK + Bedrock."""

    def __init__(
        self,
        *,
        model: Any = None,
        settings: AgentSettings | None = None,
        scaler_fn: ScalerFn | None = None,
        substitution_fn: SubstitutionFn | None = None,
        taste_fn: TasteFn | None = None,
        photo_checker_fn: PhotoCheckerFn | None = None,
        agent_factory: AgentFactory | None = None,
        system_prompt: str | None = None,
    ) -> None:
        self.settings = settings or load_agent_settings()
        self._model = model
        self._scaler_fn = scaler_fn
        self._substitution_fn = substitution_fn
        self._taste_fn = taste_fn
        self._photo_checker_fn = photo_checker_fn
        self._agent_factory = agent_factory or Agent
        self._system_prompt = system_prompt or load_prompt("cooking_chat_system.md")

    def _resolve_model(self) -> Any:
        if self._model is not None:
            return self._model
        self._model = build_bedrock_model(self.settings)
        return self._model

    def reply(
        self,
        recipe: Recipe,
        message: str,
        *,
        session_id: str,
        message_id: str | None = None,
        history: Sequence[ChatMessage] | None = None,
        language: LanguageCode | None = None,
        user_preferences: UserPreferences | None = None,
        photo_bytes: bytes | None = None,
        photo_format: ImageFormat = "jpeg",
    ) -> ChatReply:
        """Answer a user cooking question about ``recipe`` in English or Hindi.

        Returns a schema-exact ``ChatReply`` without mutating ``recipe``.
        """
        effective_lang: LanguageCode = language or recipe.display_language or "en"
        effective_message_id = message_id or _next_message_id(history)

        try:
            model = self._resolve_model()
        except Exception:
            fallback = _safe_chat_fallback(effective_lang)
            return ChatReply(
                session_id=session_id,
                message_id=effective_message_id,
                reply=fallback.reply,
                quick_replies=fallback.quick_replies,
                photo_feedback=None,
            )

        ctx = ChatToolContext(
            recipe=recipe,
            language=effective_lang,
            session_id=session_id,
            user_preferences=user_preferences,
            photo_bytes=photo_bytes,
            photo_format=photo_format,
            model=model,
            timeout_s=self.settings.timeout_s,
            max_retries=self.settings.max_retries,
            scaler_fn=self._scaler_fn,
            substitution_fn=self._substitution_fn,
            taste_fn=self._taste_fn,
            photo_checker_fn=self._photo_checker_fn,
        )
        tools = build_chat_tools(ctx)
        strands_history = _history_to_strands_messages(history)

        def _invoke(validation_hint: str | None) -> _ChatModelOutput:
            # Reset per-attempt feedback so a retried call starts cleanly.
            ctx.last_photo_feedback = None
            agent = self._agent_factory(
                model=model,
                messages=strands_history if strands_history else None,
                tools=tools,
                system_prompt=self._system_prompt,
                callback_handler=None,
            )
            turn_text = _build_turn_prompt(
                recipe=recipe,
                message=message,
                language=effective_lang,
                user_preferences=user_preferences,
                has_photo=bool(photo_bytes),
                validation_hint=validation_hint,
            )
            prompt_input: str | list[dict[str, Any]]
            if photo_bytes:
                prompt_input = [
                    {"text": turn_text},
                    {
                        "image": {
                            "format": photo_format,
                            "source": {"bytes": photo_bytes},
                        }
                    },
                ]
            else:
                prompt_input = turn_text

            result = agent(
                prompt_input,
                structured_output_model=ChatModelOutput
            )
            return result.structured_output

        output, _used_fallback = run_structured_with_reliability(
            stage="cooking_chat",
            input_summary_obj={
                "recipe_id": recipe.id,
                "message_len": len(message),
                "history_len": len(strands_history),
                "has_photo": bool(photo_bytes),
                "photo_bytes_len": len(photo_bytes or b""),
            },
            invoke_once=_invoke,
            output_model=_ChatModelOutput,
            fallback_factory=lambda _exc: _safe_chat_fallback(effective_lang),
            timeout_s=self.settings.timeout_s,
            max_retries=self.settings.max_retries,
            recipe_id=recipe.id,
            session_id=session_id,
        )

        # Prefer the grounded tool output whenever check_dish_photo actually ran.
        final_photo_feedback = (
            ctx.last_photo_feedback
            if ctx.last_photo_feedback is not None
            else (output.photo_feedback if photo_bytes else None)
        )

        # Guarantee canonical English text is never empty.
        reply_text = output.reply
        if not reply_text.en and reply_text.hi:
            reply_text = reply_text.model_copy(update={"en": reply_text.hi})

        return ChatReply(
            session_id=session_id,
            message_id=effective_message_id,
            reply=reply_text,
            quick_replies=output.quick_replies,
            photo_feedback=final_photo_feedback,
        )


_ChatModelOutput = ChatModelOutput
