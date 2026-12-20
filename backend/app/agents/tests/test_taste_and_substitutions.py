"""Unit tests for TasteAgent, SubstitutionAgent, and chat wiring (T-29)."""

from __future__ import annotations

from typing import Any

from backend.app.agents import (
    SubstitutionAgent,
    TasteAgent,
    create_cooking_chat_agent,
)
from backend.app.agents.chat import _ChatModelOutput
from backend.app.agents.config import AgentSettings
from backend.app.agents.contracts import (
    CustomiseChange,
    CustomiseResult,
    LocalizedText,
    Qualifier,
    Quantity,
    QuantitySource,
    SubstitutionOption,
    SubstitutionResult,
    Unit,
)

from .fixtures import make_halwa_recipe, make_sample_preferences


class _StubAgent:
    """Minimal stand-in for Strands ``Agent`` capturing prompts and tools."""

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
        return self._handler(self._kwargs, output_model, prompt)


def test_taste_agent_less_sweet_grounds_from_and_drops_unknown_ids() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []

    def handler(_init, output_model, prompt: str) -> CustomiseResult:
        assert output_model is CustomiseResult
        assert "less sweet" in prompt
        # Deliberately return a fabricated `from` for vague sugar (ing_4),
        # a fabricated `from` for milk (ing_3), and an unknown ingredient id.
        return CustomiseResult(
            summary=LocalizedText(
                en="Suggested reduction in sweetness.",
                hi="मिठास कम करने का सुझाव।",
            ),
            changes=[
                CustomiseChange(
                    ingredient_id="ing_4",
                    change="reduce",
                    **{
                        "from": {"value": 0.75, "unit": "cup"},
                        "to": {"value": 0.25, "unit": "cup"},
                    },
                    reason=LocalizedText(
                        en="Original sugar amount is vague; suggesting a lower amount.",
                        hi="मूल चीनी की मात्रा अस्पष्ट है; कम मात्रा का सुझाव है।",
                    ),
                ),
                CustomiseChange(
                    ingredient_id="ing_3",
                    change="reduce",
                    **{
                        "from": {"value": 2.0, "unit": "l"},
                        "to": {"value": 0.75, "unit": "l"},
                    },
                    reason=LocalizedText(
                        en="Slightly less milk reduces natural sweetness.",
                        hi="थोड़ा कम दूध प्राकृतिक मिठास घटाएगा।",
                    ),
                ),
                CustomiseChange(
                    ingredient_id="ing_ghost",
                    change="remove",
                    **{"from": {"value": 1, "unit": "cup"}, "to": None},
                    reason=LocalizedText(en="Hallucinated item.", hi="काल्पनिक सामग्री।"),
                ),
                CustomiseChange(
                    ingredient_id="suggested_ginger",
                    change="add",
                    **{
                        "from": {"value": 1, "unit": "tsp"},
                        "to": {"value": 0.5, "unit": "tsp"},
                    },
                    reason=LocalizedText(
                        en="Warm spice balances sweetness (suggestion).",
                        hi="अदरक का हल्का स्वाद मिठास संतुलित करता है (सुझाव)।",
                    ),
                ),
            ],
        )

    agent = TasteAgent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(handler, captured, **kw),
    )
    result = agent.customise(recipe, "less sweet", language="hi")

    dumped = result.model_dump(mode="json", by_alias=True)
    assert dumped["apply_hint"] == "PATCH /recipes/{id}"
    assert len(dumped["changes"]) == 3  # ing_ghost dropped

    by_id = {c["ingredient_id"]: c for c in dumped["changes"]}
    # Vague sugar MUST preserve null original value instead of fabricated 0.75 cup!
    assert by_id["ing_4"]["from"] == {"value": None, "unit": "to_taste"}
    assert by_id["ing_4"]["to"] == {"value": 0.25, "unit": "cup"}
    # Milk `from` MUST match actual recipe 1.0 l instead of fabricated 2.0 l!
    assert by_id["ing_3"]["from"] == {"value": 1.0, "unit": "l"}
    assert by_id["ing_3"]["to"] == {"value": 0.75, "unit": "l"}
    # Added item MUST have from=None.
    assert by_id["suggested_ginger"]["from"] is None
    # Original recipe untouched.
    assert recipe.ingredients[2].quantity.value == 1.0


def test_taste_agent_uses_scaled_servings_and_saved_preferences() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []

    def handler(_init, _output_model, prompt: str) -> CustomiseResult:
        assert "Servings basis: 8" in prompt
        assert "Less sweet please" in prompt
        assert "from={value: 6.0, unit: 'tbsp'}" in prompt
        return CustomiseResult(
            summary=LocalizedText(en="Scaled suggestion.", hi="बढ़ी हुई सर्विंग का सुझाव।"),
            changes=[
                CustomiseChange(
                    ingredient_id="ing_2",
                    change="reduce",
                    **{
                        "from": {"value": 3.0, "unit": "tbsp"},
                        "to": {"value": 4.0, "unit": "tbsp"},
                    },
                    reason=LocalizedText(en="Lighter ghee.", hi="हल्का घी।"),
                )
            ],
        )

    agent = TasteAgent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(handler, captured, **kw),
    )
    result = agent.customise(
        recipe,
        None,
        servings=8,
        user_preferences=make_sample_preferences(),
    )
    assert result.changes[0].from_quantity == {"value": 6.0, "unit": "tbsp"}
    assert result.changes[0].to_quantity == {"value": 4.0, "unit": "tbsp"}


def test_taste_agent_edge_cases_and_fallback(monkeypatch) -> None:
    recipe = make_halwa_recipe()
    monkeypatch.delenv("BEDROCK_MODEL_ID", raising=False)

    agent_no_model = TasteAgent()
    empty_pref = agent_no_model.customise(recipe, "")
    assert empty_pref.changes == []

    bad_servings = agent_no_model.customise(recipe, "less sweet", servings=0)
    assert bad_servings.changes == []

    no_creds = agent_no_model.customise(recipe, "less sweet")
    assert no_creds.changes == []
    assert no_creds.summary.en
    assert no_creds.summary.hi

    calls = {"count": 0}

    def failing(_init, _output_model, _prompt):
        calls["count"] += 1
        raise RuntimeError("Bedrock unavailable")

    agent_fail = TasteAgent(
        model=object(),
        settings=AgentSettings(
            aws_region="ap-south-1",
            bedrock_region="ap-south-1",
            bedrock_model_id="test-model",
            max_retries=1,
        ),
        agent_factory=lambda **kw: _StubAgent(failing, [], **kw),
    )
    fb = agent_fail.customise(recipe, "less sweet")
    assert calls["count"] == 2
    assert fb.changes == []
    assert fb.summary.hi


def test_substitution_agent_enforces_agent_suggestion_and_approx_qualifier() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []

    def handler(_init, output_model, prompt: str) -> SubstitutionResult:
        assert output_model is SubstitutionResult
        assert "avoid" in prompt.lower()
        assert "peanuts" in prompt
        # Return wrong ingredient_id and overly assertive `exact` / `audio` tags.
        return SubstitutionResult(
            ingredient_id="wrong_id",
            options=[
                SubstitutionOption(
                    name=LocalizedText(en="Coconut oil", hi="नारियल का तेल"),
                    quantity=Quantity(
                        value=3.0,
                        unit=Unit.tbsp,
                        qualifier=Qualifier.exact,
                        source=QuantitySource.audio,
                    ),
                    impact=LocalizedText(
                        en="Adds mild coconut aroma.",
                        hi="हल्की नारियल की खुशबू देता है।",
                    ),
                ),
                SubstitutionOption(
                    name=LocalizedText(en="Unsalted butter", hi="बिना नमक वाला मक्खन"),
                    quantity=Quantity(
                        value=None,
                        unit=Unit.to_taste,
                        qualifier=Qualifier.approx,
                        source=QuantitySource.user,
                    ),
                    impact=LocalizedText(
                        en="Similar richness; watch heat so milk solids do not burn.",
                        hi="समान स्वाद; मक्खन जले नहीं इसके लिए आँच धीमी रखें।",
                    ),
                ),
            ],
        )

    agent = SubstitutionAgent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(handler, captured, **kw),
    )
    result = agent.suggest(
        recipe,
        "ghee",
        reason="out of ghee",
        user_preferences=make_sample_preferences(),
        language="hi",
    )

    assert result.ingredient_id == "ing_2"
    assert len(result.options) == 2
    assert result.options[0].quantity.source == QuantitySource.agent_suggestion
    assert result.options[0].quantity.qualifier == Qualifier.approx
    assert result.options[1].quantity.source == QuantitySource.agent_suggestion
    assert result.options[1].quantity.qualifier == Qualifier.vague


def test_substitution_agent_unknown_ingredient_and_fallback(monkeypatch) -> None:
    recipe = make_halwa_recipe()
    monkeypatch.delenv("BEDROCK_MODEL_ID", raising=False)

    called = {"count": 0}

    def handler(_init, _output_model, _prompt):
        called["count"] += 1
        raise RuntimeError("Should not be called for missing ingredient")

    agent = SubstitutionAgent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(handler, [], **kw),
    )
    missing = agent.suggest(recipe, "saffron")
    assert missing.options == []
    assert called["count"] == 0

    no_creds = SubstitutionAgent().suggest(recipe, "ing_2")
    assert no_creds.ingredient_id == "ing_2"
    assert no_creds.options == []


def test_create_cooking_chat_agent_wires_taste_and_substitution_agents() -> None:
    recipe = make_halwa_recipe()
    captured: list[dict[str, Any]] = []

    def dispatch(init_kwargs, output_model, prompt):
        if output_model is CustomiseResult:
            return CustomiseResult(
                summary=LocalizedText(en="Less sweet tweak.", hi="कम मीठा सुझाव।"),
                changes=[
                    CustomiseChange(
                        ingredient_id="ing_4",
                        change="reduce",
                        **{
                            "from": {"value": None, "unit": "to_taste"},
                            "to": {"value": 0.25, "unit": "cup"},
                        },
                        reason=LocalizedText(en="Suggested cut.", hi="कम करने का सुझाव।"),
                    )
                ],
            )
        if output_model is SubstitutionResult:
            return SubstitutionResult(
                ingredient_id="ing_2",
                options=[
                    SubstitutionOption(
                        name=LocalizedText(en="Coconut oil", hi="नारियल का तेल"),
                        quantity=Quantity(
                            value=3.0,
                            unit=Unit.tbsp,
                            qualifier=Qualifier.approx,
                            source=QuantitySource.agent_suggestion,
                        ),
                        impact=LocalizedText(en="Lighter aroma.", hi="हल्की खुशबू।"),
                    )
                ],
            )

        tool_map = {t.tool_name: t for t in init_kwargs["tools"]}
        taste_res = tool_map["apply_taste_preferences"](text="less sweet")
        sub_res = tool_map["suggest_substitution"](ingredient_id="ing_2", reason="vegan")
        assert taste_res["status"] == "ok"
        assert taste_res["is_suggestion"] is True
        assert taste_res["original_recipe_modified"] is False
        assert taste_res["changes"][0]["from"] == {"value": None, "unit": "to_taste"}
        assert sub_res["status"] == "ok"
        assert sub_res["is_suggestion"] is True
        assert sub_res["options"][0]["quantity"]["source"] == "agent_suggestion"
        return _ChatModelOutput(
            reply=LocalizedText(
                en="Suggestion: cut sugar gently in Step 4 and swap ghee in Step 2.",
                hi="सुझाव: चरण 4 में चीनी कम रखें और चरण 2 में घी बदलें।",
            )
        )

    chat_agent = create_cooking_chat_agent(
        model=object(),
        agent_factory=lambda **kw: _StubAgent(dispatch, captured, **kw),
    )
    reply = chat_agent.reply(
        recipe,
        "Make it less sweet and vegan",
        session_id="sess_wired",
        language="hi",
    )
    assert "Step 4" in (reply.reply.en or "")
    assert "चरण 4" in (reply.reply.hi or "")
    # Chat call + TasteAgent call + SubstitutionAgent call all shared the factory.
    assert len(captured) == 3
