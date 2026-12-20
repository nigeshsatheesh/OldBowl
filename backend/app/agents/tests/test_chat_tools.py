"""Unit tests for all six CookingChatAgent Strands tools."""

from __future__ import annotations

from typing import Any

from backend.app.agents.contracts import (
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
)
from backend.app.agents.tools import ChatToolContext, build_chat_tools

from .fixtures import make_halwa_recipe, make_sample_preferences


def _tools_by_name(ctx: ChatToolContext) -> dict:
    return {t.tool_name: t for t in build_chat_tools(ctx)}


def test_get_recipe_returns_original_and_flags_vague_or_missing() -> None:
    recipe = make_halwa_recipe()
    ctx = ChatToolContext(recipe=recipe)
    tools = _tools_by_name(ctx)

    result = tools["get_recipe"]()

    assert result["data_origin"] == "original_recipe"
    assert result["id"] == recipe.id
    assert result["base_servings"] == 4
    assert result["base_servings_assumed"] is True
    assert set(result["vague_or_missing_ingredient_ids"]) == {"ing_4", "ing_5", "ing_6"}
    assert len(result["open_uncertainties"]) == 3
    assert [s["step_number"] for s in result["steps"]] == [1, 2, 3, 4, 5]
    assert "get_recipe" in ctx.tools_called


def test_scale_recipe_doubles_exact_and_never_scales_vague_or_missing() -> None:
    recipe = make_halwa_recipe()
    ctx = ChatToolContext(recipe=recipe)
    tools = _tools_by_name(ctx)

    result = tools["scale_recipe"](servings=8)

    assert result["data_origin"] == "scaled_from_recipe"
    assert result["original_recipe_modified"] is False
    assert result["using_fallback_scaler"] is False
    assert result["servings"] == 8
    assert result["base_servings"] == 4

    by_id = {item["id"]: item for item in result["ingredients"]}
    assert by_id["ing_1"]["quantity"]["value"] == 2.0
    assert by_id["ing_1"]["quantity"]["unit"] == "kg"
    assert by_id["ing_2"]["quantity"]["value"] == 6.0
    assert by_id["ing_2"]["quantity"]["unit"] == "tbsp"
    assert by_id["ing_3"]["quantity"]["value"] == 2.0
    assert by_id["ing_3"]["quantity"]["unit"] == "l"

    # Vague and missing quantities must NOT be multiplied or invented.
    for vague_id in ("ing_4", "ing_5", "ing_6"):
        assert by_id[vague_id]["quantity"]["value"] is None
        assert by_id[vague_id]["display_hint"] == "adjust_to_taste"

    # Original recipe stays untouched.
    assert recipe.ingredients[0].quantity.value == 1.0


def test_scale_recipe_bumps_tsp_to_tbsp_and_rejects_invalid_servings() -> None:
    recipe = Recipe(
        id="r-tsp",
        title=LocalizedText(en="Spice Mix"),
        base_servings=2,
        ingredients=[
            Ingredient(
                id="i1",
                name=LocalizedText(en="Cumin"),
                quantity=Quantity(value=1.5, unit=Unit.tsp, qualifier=Qualifier.exact),
            )
        ],
        steps=[
            Step(id="step_1", order=1, text=LocalizedText(en="Mix spices.")),
        ],
    )
    ctx = ChatToolContext(recipe=recipe)
    tools = _tools_by_name(ctx)

    scaled = tools["scale_recipe"](servings=4)
    assert scaled["ingredients"][0]["quantity"]["value"] == 1.0
    assert scaled["ingredients"][0]["quantity"]["unit"] == "tbsp"

    invalid = tools["scale_recipe"](servings=0)
    assert "error" in invalid
    assert invalid["original_recipe_modified"] is False


def test_scale_recipe_prefers_injected_teammate_scaler() -> None:
    recipe = make_halwa_recipe()

    def mock_scaler(r: Recipe, servings: int) -> ScaleResult:
        return ScaleResult(
            servings=servings,
            base_servings=r.base_servings,
            base_servings_assumed=r.base_servings_assumed,
            ingredients=[
                ScaledIngredient(
                    id="ing_1",
                    quantity=Quantity(value=1.5, unit=Unit.kg, qualifier=Qualifier.exact),
                )
            ],
        )

    ctx = ChatToolContext(recipe=recipe, scaler_fn=mock_scaler)
    tools = _tools_by_name(ctx)

    result = tools["scale_recipe"](servings=6)
    assert result["using_fallback_scaler"] is False
    assert result["ingredients"][0]["quantity"]["value"] == 1.5


def test_get_step_supports_id_and_number_and_missing_step() -> None:
    recipe = make_halwa_recipe()
    ctx = ChatToolContext(recipe=recipe)
    tools = _tools_by_name(ctx)

    by_id = tools["get_step"](step_id="step_2")
    assert by_id["found"] is True
    assert by_id["step"]["step_number"] == 2
    assert "deeper orange" in by_id["step"]["cue"]["en"]
    assert {i["id"] for i in by_id["ingredients"]} == {"ing_1", "ing_2"}

    by_num = tools["get_step"](step_id="4")
    assert by_num["found"] is True
    assert by_num["step"]["id"] == "step_4"
    assert {u["id"] for u in by_num["uncertainties"]} == {"unc_1", "unc_2"}

    by_label = tools["get_step"](step_id="Step 5")
    assert by_label["found"] is True
    assert by_label["step"]["id"] == "step_5"

    missing = tools["get_step"](step_id="step_99")
    assert missing["found"] is False
    assert len(missing["available_steps"]) == 5


def test_suggest_substitution_without_delegate_does_not_invent_quantities() -> None:
    recipe = make_halwa_recipe()
    ctx = ChatToolContext(recipe=recipe)
    tools = _tools_by_name(ctx)

    res = tools["suggest_substitution"](ingredient_id="ing_2", reason="vegan")
    assert res["found"] is True
    assert res["status"] == "delegate_unavailable"
    assert res["is_suggestion"] is True
    assert res["source"] == "agent_suggestion"
    assert res["original_recipe_modified"] is False
    assert res["options"] == []
    assert res["original_ingredient"]["quantity"]["value"] == 3.0

    missing = tools["suggest_substitution"](ingredient_id="khoya")
    assert missing["found"] is False
    assert missing["is_suggestion"] is True


def test_suggest_substitution_uses_injected_delegate() -> None:
    recipe = make_halwa_recipe()

    def mock_sub(_r: Recipe, ing: Ingredient, _reason: str, _lang: str) -> SubstitutionResult:
        return SubstitutionResult(
            ingredient_id=ing.id,
            options=[
                SubstitutionOption(
                    name=LocalizedText(en="Coconut oil", hi="नारियल का तेल"),
                    quantity=Quantity(
                        value=3.0,
                        unit=Unit.tbsp,
                        qualifier=Qualifier.approx,
                        source=QuantitySource.agent_suggestion,
                    ),
                    impact=LocalizedText(
                        en="Mild coconut aroma instead of rich ghee flavour.",
                        hi="घी की जगह हल्की नारियल की खुशबू।",
                    ),
                )
            ],
        )

    ctx = ChatToolContext(recipe=recipe, substitution_fn=mock_sub)
    tools = _tools_by_name(ctx)

    res = tools["suggest_substitution"](ingredient_id="ghee", reason="no ghee")
    assert res["status"] == "ok"
    assert res["is_suggestion"] is True
    assert res["ingredient_id"] == "ing_2"
    assert res["options"][0]["name"]["en"] == "Coconut oil"
    assert res["options"][0]["quantity"]["qualifier"] == "approx"


def test_apply_taste_preferences_fallback_and_delegate_aliases() -> None:
    recipe = make_halwa_recipe()
    prefs = make_sample_preferences()
    ctx = ChatToolContext(recipe=recipe, user_preferences=prefs)
    tools = _tools_by_name(ctx)

    # Blank text falls back to saved preferences.
    res = tools["apply_taste_preferences"](text="")
    assert res["status"] == "delegate_unavailable"
    assert res["is_suggestion"] is True
    assert res["original_recipe_modified"] is False
    assert res["preferences_text"] == "Less sweet please"
    assert res["changes"] == []

    def mock_taste(_r: Recipe, _txt: str, _p, _lang: str) -> CustomiseResult:
        return CustomiseResult(
            summary=LocalizedText(
                en="Suggestion: use less sugar than typical halwa.",
                hi="सुझाव: सामान्य हलवे से कम चीनी लें।",
            ),
            changes=[
                CustomiseChange(
                    ingredient_id="ing_4",
                    change="reduce",
                    **{
                        "from": {"value": None, "unit": "to_taste"},
                        "to": {"value": 0.25, "unit": "cup"},
                    },
                    reason=LocalizedText(
                        en="Original recipe is vague ('thoda sa'); this is a suggestion.",
                        hi="मूल रेसिपी में मात्रा स्पष्ट नहीं है; यह केवल एक सुझाव है।",
                    ),
                )
            ],
        )

    ctx_with_delegate = ChatToolContext(
        recipe=recipe, user_preferences=prefs, taste_fn=mock_taste
    )
    res2 = _tools_by_name(ctx_with_delegate)["apply_taste_preferences"](
        text="less sweet"
    )
    assert res2["status"] == "ok"
    assert res2["is_suggestion"] is True
    assert res2["original_recipe_modified"] is False
    assert res2["apply_hint"] == "PATCH /recipes/{id}"
    assert res2["changes"][0]["from"] == {"value": None, "unit": "to_taste"}
    assert res2["changes"][0]["to"] == {"value": 0.25, "unit": "cup"}


def test_check_dish_photo_without_and_with_photo() -> None:
    recipe = make_halwa_recipe()
    no_photo_ctx = ChatToolContext(recipe=recipe)
    res_missing = _tools_by_name(no_photo_ctx)["check_dish_photo"](step_id="step_2")
    assert res_missing["available"] is False
    assert res_missing["matched_step_id"] == "step_2"

    bad_step_ctx = ChatToolContext(recipe=recipe, photo_bytes=b"fake-jpeg")
    res_bad = _tools_by_name(bad_step_ctx)["check_dish_photo"](step_id="step_99")
    assert res_bad["available"] is False

    def mock_checker(_r: Recipe, step: Step, _b: bytes, _fmt: str, _lang: str) -> PhotoFeedback:
        return PhotoFeedback(
            on_track=True,
            matched_step_id=step.id,
            observations=[
                LocalizedText(
                    en="Carrots appear deeper orange.",
                    hi="गाजर का रंग गहरा नारंगी दिख रहा है।",
                )
            ],
            advice=LocalizedText(
                en="Step 2 cue looks met — ready for Step 3 milk.",
                hi="चरण 2 का संकेत पूरा लग रहा है — चरण 3 में दूध डाल सकते हैं।",
            ),
        )

    photo_ctx = ChatToolContext(
        recipe=recipe,
        photo_bytes=b"\xff\xd8\xff\xe0",
        photo_format="jpeg",
        photo_checker_fn=mock_checker,
    )
    res_ok = _tools_by_name(photo_ctx)["check_dish_photo"](step_id="2")
    assert res_ok["available"] is True
    assert res_ok["is_suggestion"] is True
    assert res_ok["photo_feedback"]["on_track"] is True
    assert res_ok["photo_feedback"]["matched_step_id"] == "step_2"
    assert photo_ctx.last_photo_feedback is not None
    assert photo_ctx.last_photo_feedback.matched_step_id == "step_2"


def test_check_dish_photo_bedrock_multimodal_path(monkeypatch) -> None:
    from backend.app.agents import tools as tools_mod

    captured: dict[str, Any] = {}

    class _FakeVisionAgent:
        def __init__(self, **kwargs: Any) -> None:
            captured["init"] = kwargs

        def structured_output(self, output_model, content_blocks):
            captured["output_model"] = output_model
            captured["content_blocks"] = content_blocks
            return PhotoFeedback(
                on_track=None,
                matched_step_id=None,
                observations=[
                    LocalizedText(
                        en="Steam obscures the colour slightly.",
                        hi="भाप के कारण रंग थोड़ा धुंधला दिख रहा है।",
                    )
                ],
                advice=LocalizedText(
                    en="Please take a clearer photo for Step 2.",
                    hi="कृपया चरण 2 की एक साफ़ फ़ोटो लें।",
                ),
            )

    monkeypatch.setattr(tools_mod, "Agent", _FakeVisionAgent)

    recipe = make_halwa_recipe()
    ctx = ChatToolContext(
        recipe=recipe,
        model=object(),
        photo_bytes=b"\xff\xd8\xff\xe0",
        photo_format="jpeg",
        language="hi",
    )
    result = _tools_by_name(ctx)["check_dish_photo"](step_id="step_2")

    assert result["available"] is True
    assert result["photo_feedback"]["on_track"] is None
    assert result["photo_feedback"]["matched_step_id"] == "step_2"
    assert captured["output_model"] is PhotoFeedback
    assert any("image" in block for block in captured["content_blocks"])
