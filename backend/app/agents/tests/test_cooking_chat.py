"""Unit tests for CookingChatAgent behavior, EN/HI replies, reliability, and photos."""

from __future__ import annotations

from typing import Any

from backend.app.agents.chat import CookingChatAgent, _ChatModelOutput
from backend.app.agents.config import AgentSettings, load_agent_settings
from backend.app.agents.contracts import (
    ChatReply,
    LocalizedText,
    PhotoFeedback,
)

from .fixtures import make_halwa_recipe, make_sample_history, make_sample_preferences


class _StubAgent:
    """Minimal stand-in for Strands ``Agent`` capturing inputs for assertions."""

    def __init__(self, handler, captured: list[dict[str, Any]], **kwargs: Any) -> None:
        self._handler = handler
        self._kwargs = kwargs
        self._captured = captured


    def __call__(self, prompt, *, structured_output_model):
        from types import SimpleNamespace

        output = self.structured_output(
            structured_output_model, prompt
        )
        return SimpleNamespace(structured_output=output)

    def structured_output(self, output_model, prompt):
        self._captured.append(
            {
                "init": self._kwargs,
                "output_model": output_model,
                "prompt": prompt,
            }
        )
        return self._handler(self._kwargs, prompt)


def test_cooking_chat_english_and_hindi_step_references() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []

    def handler(init_kwargs: dict[str, Any], prompt: Any) -> _ChatModelOutput:
        # Simulate calling get_step tool before answering.
        tool_map = {t.tool_name: t for t in init_kwargs["tools"]}
        tool_map["get_step"](step_id="step_2")
        assert len(tool_map) == 6
        return _ChatModelOutput(
            reply=LocalizedText(
                en="In Step 2, keep sautéing the carrots until deeper orange and raw smell is gone before Step 3.",
                hi="चरण 2 में गाजर को गहरा नारंगी होने और कच्ची खुशबू जाने तक भूनिए, तभी चरण 3 में दूध डालें।",
            ),
            quick_replies=[
                LocalizedText(en="Scale to 8 servings", hi="8 लोगों के लिए माप"),
                LocalizedText(en="Reduce sugar", hi="चीनी कम करें"),
            ],
        )

    agent = CookingChatAgent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(handler, captured, **kw),
    )

    reply = agent.reply(
        recipe,
        "दूध कब डालना है?",
        session_id="sess_1",
        history=make_sample_history(),
        language="hi",
        user_preferences=make_sample_preferences(),
    )

    assert isinstance(reply, ChatReply)
    assert reply.session_id == "sess_1"
    assert reply.message_id == "msg_4"
    assert "Step 2" in (reply.reply.en or "")
    assert "चरण 2" in (reply.reply.hi or "")
    assert len(reply.quick_replies) == 2
    assert reply.photo_feedback is None
    assert captured[0]["init"]["messages"] is not None
    assert len(captured[0]["init"]["messages"]) == 2
    assert "Requested language: hi" in captured[0]["prompt"]


def test_cooking_chat_prefers_tool_photo_feedback_when_photo_attached() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []

    def mock_photo_checker(_r, step, _bytes, _fmt, _lang) -> PhotoFeedback:
        return PhotoFeedback(
            on_track=True,
            matched_step_id=step.id,
            observations=[
                LocalizedText(en="Looks glossy orange.", hi="चमकदार नारंगी दिख रहा है।")
            ],
            advice=LocalizedText(
                en="Step 2 looks ready — move to Step 3.",
                hi="चरण 2 तैयार लग रहा है — चरण 3 पर बढ़ें।",
            ),
        )

    def handler(init_kwargs: dict[str, Any], prompt: Any) -> _ChatModelOutput:
        assert isinstance(prompt, list)
        assert any("image" in block for block in prompt)
        tool_map = {t.tool_name: t for t in init_kwargs["tools"]}
        tool_map["check_dish_photo"](step_id="step_2")
        return _ChatModelOutput(
            reply=LocalizedText(
                en="Your carrots look on track for Step 2.",
                hi="आपकी गाजर चरण 2 के अनुसार सही लग रही हैं।",
            ),
            photo_feedback=None,
        )

    agent = CookingChatAgent(
        model=object(),
        photo_checker_fn=mock_photo_checker,
        agent_factory=lambda **kw: _StubAgent(handler, captured, **kw),
    )

    reply = agent.reply(
        recipe,
        "Are the carrots ready for milk?",
        session_id="sess_photo",
        language="en",
        photo_bytes=b"\xff\xd8\xff\xe0",
        photo_format="jpeg",
    )

    assert reply.photo_feedback is not None
    assert reply.photo_feedback.on_track is True
    assert reply.photo_feedback.matched_step_id == "step_2"


def test_cooking_chat_validation_reprompt_then_succeeds() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []
    calls = {"count": 0}

    def handler(_init_kwargs: dict[str, Any], prompt: Any) -> _ChatModelOutput:
        calls["count"] += 1
        if calls["count"] == 1:
            # Trigger a real Pydantic ValidationError.
            _ChatModelOutput.model_validate({"reply": "not-a-localized-object"})
        assert "failed schema validation" in prompt
        return _ChatModelOutput(
            reply=LocalizedText(en="Recovered in Step 1.", hi="चरण 1 में सही उत्तर।"),
        )

    agent = CookingChatAgent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(handler, captured, **kw),
    )

    reply = agent.reply(recipe, "Help", session_id="sess_val")
    assert calls["count"] == 2
    assert reply.reply.en == "Recovered in Step 1."


def test_cooking_chat_retries_transient_error_then_falls_back_safely() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []
    calls = {"count": 0}

    def failing_handler(_init_kwargs: dict[str, Any], _prompt: Any) -> _ChatModelOutput:
        calls["count"] += 1
        raise RuntimeError("Bedrock throttled")

    agent = CookingChatAgent(
        model=object(),
        settings=AgentSettings(
            aws_region="ap-south-1",
            bedrock_region="ap-south-1",
            bedrock_model_id="test-model",
            max_retries=1,
        ),
        agent_factory=lambda **kw: _StubAgent(failing_handler, captured, **kw),
    )

    reply = agent.reply(recipe, "How much sugar?", session_id="sess_err", language="hi")
    # 1 initial + 1 retry = 2 total attempts.
    assert calls["count"] == 2
    assert reply.session_id == "sess_err"
    assert reply.reply.en
    assert reply.reply.hi
    assert len(reply.quick_replies) >= 1


def test_cooking_chat_missing_bedrock_model_id_returns_safe_fallback(monkeypatch) -> None:
    monkeypatch.delenv("BEDROCK_MODEL_ID", raising=False)
    recipe = make_halwa_recipe()
    agent = CookingChatAgent()

    reply = agent.reply(recipe, "Hello", session_id="sess_nocred")
    assert reply.session_id == "sess_nocred"
    assert reply.reply.en
    assert reply.reply.hi


def test_load_agent_settings_clamps_temperature(monkeypatch) -> None:
    monkeypatch.setenv("AWS_REGION", "ap-south-1")
    monkeypatch.setenv("BEDROCK_REGION", "us-east-1")
    monkeypatch.setenv("BEDROCK_MODEL_ID", "anthropic.claude-test")

    settings = load_agent_settings(temperature=0.9)
    assert settings.aws_region == "ap-south-1"
    assert settings.bedrock_region == "us-east-1"
    assert settings.bedrock_model_id == "anthropic.claude-test"
    assert settings.temperature == 0.3
