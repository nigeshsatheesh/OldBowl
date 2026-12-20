"""Multi-scenario evaluation and regression suite for T-44.

Covers:
1. Golden path: Dadi's Gajar ka Halwa
2. Extra recording mock: Tadka Dal
3. Extra recording mock: Masala Chai
4. Negative regression checks proving the evaluator catches invented quantities,
   <90% ingredient capture, missing uncertainties, missing Hindi Devanagari /
   step citations, fabricated taste `from`, and mislabeled substitutions.
"""

from __future__ import annotations

import json
from pathlib import Path

from backend.app.agents.contracts import (
    ChatReply,
    CueType,
    CustomiseChange,
    CustomiseResult,
    Ingredient,
    LocalizedText,
    Qualifier,
    Quantity,
    QuantitySource,
    Recipe,
    Stage,
    Step,
    SubstitutionOption,
    SubstitutionResult,
    Uncertainty,
    UncertaintyState,
    UncertaintyType,
    Unit,
)
from backend.app.agents.eval import (
    EvalSummary,
    evaluate_chat_reply,
    evaluate_customise_result,
    evaluate_extraction,
    evaluate_substitution_result,
    evaluate_uncertainties,
    format_eval_report,
    main as eval_main,
)

from .fixtures import make_halwa_recipe


def _make_tadka_dal_recipe() -> Recipe:
    """Extra mock recording #1: Tadka Dal with vague water/salt and missing hing."""
    return Recipe(
        id="mock-tadka-dal",
        title=LocalizedText(en="Home Tadka Dal", hi="घर की तड़का दाल"),
        source_language="hi",
        display_language="hi",
        base_servings=4,
        ingredients=[
            Ingredient(
                id="ing_1",
                name=LocalizedText(en="Toor dal", hi="तूर दाल"),
                quantity=Quantity(value=1.0, unit=Unit.cup, qualifier=Qualifier.exact),
            ),
            Ingredient(
                id="ing_2",
                name=LocalizedText(en="Water", hi="पानी"),
                quantity=Quantity(
                    value=None,
                    unit=Unit.other,
                    qualifier=Qualifier.vague,
                    vague_text="andaaze se",
                ),
                uncertainty_ids=["unc_1"],
            ),
            Ingredient(
                id="ing_3",
                name=LocalizedText(en="Salt", hi="नमक"),
                quantity=Quantity(
                    value=None,
                    unit=Unit.to_taste,
                    qualifier=Qualifier.vague,
                    vague_text="swaad anusaar",
                ),
                uncertainty_ids=["unc_2"],
            ),
            Ingredient(
                id="ing_4",
                name=LocalizedText(en="Ghee", hi="घी"),
                quantity=Quantity(value=2.0, unit=Unit.tbsp, qualifier=Qualifier.exact),
            ),
            Ingredient(
                id="ing_5",
                name=LocalizedText(en="Asafoetida (hing)", hi="हींग"),
                quantity=Quantity(value=None, unit=Unit.pinch, qualifier=Qualifier.missing),
                uncertainty_ids=["unc_3"],
            ),
        ],
        steps=[
            Step(
                id="step_1",
                order=1,
                text=LocalizedText(en="Boil dal with water and salt.", hi="दाल, पानी और नमक उबालें।"),
                stage=Stage.simmer,
                ingredient_ids=["ing_1", "ing_2", "ing_3"],
            ),
            Step(
                id="step_2",
                order=2,
                text=LocalizedText(en="Prepare ghee and hing tadka.", hi="घी और हींग का तड़का लगाएँ।"),
                cue=LocalizedText(
                    en="Ghee is fragrant and sizzling gently.",
                    hi="घी में से अच्छी खुशबू आने लगे और हल्का छौंक आवाज़ करे।",
                ),
                cue_type=CueType.smell,
                stage=Stage.finish,
                ingredient_ids=["ing_4", "ing_5"],
            ),
        ],
        uncertainties=[
            Uncertainty(
                id="unc_1",
                type=UncertaintyType.vague_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_2"},
                question=LocalizedText(en="How much water?", hi="कितना पानी?"),
            ),
            Uncertainty(
                id="unc_2",
                type=UncertaintyType.vague_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_3"},
                question=LocalizedText(en="How much salt?", hi="कितना नमक?"),
            ),
            Uncertainty(
                id="unc_3",
                type=UncertaintyType.missing_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_5"},
                question=LocalizedText(en="How much hing?", hi="कितनी हींग?"),
            ),
        ],
    )


def _make_masala_chai_recipe() -> Recipe:
    """Extra mock recording #2: Masala Chai with vague tea leaves and missing ginger."""
    return Recipe(
        id="mock-masala-chai",
        title=LocalizedText(en="Masala Chai", hi="मसाला चाय"),
        source_language="hi",
        display_language="en",
        base_servings=2,
        ingredients=[
            Ingredient(
                id="ing_1",
                name=LocalizedText(en="Water", hi="पानी"),
                quantity=Quantity(value=1.0, unit=Unit.cup, qualifier=Qualifier.exact),
            ),
            Ingredient(
                id="ing_2",
                name=LocalizedText(en="Milk", hi="दूध"),
                quantity=Quantity(value=1.0, unit=Unit.cup, qualifier=Qualifier.exact),
            ),
            Ingredient(
                id="ing_3",
                name=LocalizedText(en="Tea leaves", hi="चाय की पत्ती"),
                quantity=Quantity(
                    value=None,
                    unit=Unit.tsp,
                    qualifier=Qualifier.vague,
                    vague_text="thoda sa",
                ),
                uncertainty_ids=["unc_1"],
            ),
            Ingredient(
                id="ing_4",
                name=LocalizedText(en="Ginger", hi="अदरक"),
                quantity=Quantity(value=None, unit=Unit.piece, qualifier=Qualifier.missing),
                uncertainty_ids=["unc_2"],
            ),
        ],
        steps=[
            Step(
                id="step_1",
                order=1,
                text=LocalizedText(en="Boil water with crushed ginger and tea leaves.", hi="पानी में अदरक और चाय पत्ती उबालें।"),
                stage=Stage.simmer,
                ingredient_ids=["ing_1", "ing_3", "ing_4"],
            ),
            Step(
                id="step_2",
                order=2,
                text=LocalizedText(en="Add milk and simmer until colour deepens.", hi="दूध डालकर रंग गहरा होने तक उबालें।"),
                cue=LocalizedText(
                    en="Rich caramel colour and gentle froth rises.",
                    hi="गाढ़ा सुनहरा रंग और हल्का झाग ऊपर आए।",
                ),
                cue_type=CueType.visual,
                stage=Stage.finish,
                ingredient_ids=["ing_2"],
            ),
        ],
        uncertainties=[
            Uncertainty(
                id="unc_1",
                type=UncertaintyType.vague_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_3"},
                question=LocalizedText(en="How much tea leaves?", hi="चाय पत्ती कितनी डालें?"),
            ),
            Uncertainty(
                id="unc_2",
                type=UncertaintyType.missing_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_4"},
                question=LocalizedText(en="How much ginger?", hi="अदरक कितना डालें?"),
            ),
        ],
    )


def test_t44_regression_suite_passes_all_three_scenarios() -> None:
    scenarios = [
        (make_halwa_recipe(), ["deeper orange", "raw smell"]),
        (_make_tadka_dal_recipe(), ["fragrant"]),
        (_make_masala_chai_recipe(), ["caramel"]),
    ]

    checks = []
    for recipe, cues in scenarios:
        checks.append(evaluate_extraction(recipe, recipe.model_copy(deep=True), required_cue_keywords=cues))
        checks.append(evaluate_uncertainties(recipe, recipe.model_copy(deep=True)))

    halwa = make_halwa_recipe()
    checks.append(
        evaluate_chat_reply(
            ChatReply(
                session_id="eval_1",
                message_id="msg_2",
                reply=LocalizedText(
                    en="In Step 2, sauté the carrots until deeper orange before Step 3.",
                    hi="चरण 2 में गाजर को गहरा नारंगी होने तक भूनें, फिर चरण 3 पर जाएँ।",
                ),
                quick_replies=[LocalizedText(en="Scale to 8 servings", hi="8 सर्विंग करें")],
            ),
            name="chat:halwa_hi",
            language="hi",
            required_step_numbers=[2, 3],
        )
    )
    checks.append(
        evaluate_customise_result(
            CustomiseResult(
                summary=LocalizedText(
                    en="Suggestion to reduce sweetness.",
                    hi="मिठास कम करने का सुझाव।",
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
                            en="Original amount is vague; suggesting less sugar.",
                            hi="मूल मात्रा स्पष्ट नहीं है; कम चीनी का सुझाव है।",
                        ),
                    )
                ],
            ),
            halwa,
        )
    )
    checks.append(
        evaluate_substitution_result(
            SubstitutionResult(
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
                        impact=LocalizedText(
                            en="Mild coconut aroma.",
                            hi="हल्की नारियल की खुशबू।",
                        ),
                    )
                ],
            ),
            expected_ingredient_id="ing_2",
        )
    )

    summary = EvalSummary(checks=checks)
    assert summary.passed, format_eval_report(summary)
    assert "PASS" in format_eval_report(summary)


def test_t44_eval_catches_invented_quantity_and_low_capture() -> None:
    expected = make_halwa_recipe()
    actual = expected.model_copy(deep=True)
    # Drop one ingredient (5/6 = 83% < 90%) and invent an exact quantity for sugar.
    actual.ingredients = [ing for ing in actual.ingredients if ing.id != "ing_6"]
    for ing in actual.ingredients:
        if ing.id == "ing_4":
            ing.quantity = Quantity(
                value=0.5,
                unit=Unit.cup,
                qualifier=Qualifier.exact,
                source=QuantitySource.audio,
            )

    res = evaluate_extraction(expected, actual)
    assert res.passed is False
    assert res.details["invented_count"] == 1
    assert any("capture" in issue.lower() for issue in res.issues)
    assert any("invented" in issue.lower() for issue in res.issues)


def test_t44_eval_catches_missing_uncertainty_and_bad_chat_or_taste_or_sub() -> None:
    recipe = make_halwa_recipe()
    no_unc = recipe.model_copy(deep=True)
    no_unc.uncertainties = []
    assert evaluate_uncertainties(recipe, no_unc).passed is False

    bad_chat = ChatReply(
        session_id="s1",
        message_id="m1",
        reply=LocalizedText(en="Just cook it until ready.", hi="step 2 ok"),
        quick_replies=[],
    )
    chat_res = evaluate_chat_reply(
        bad_chat, language="hi", required_step_numbers=[2]
    )
    assert chat_res.passed is False
    assert any("devanagari" in i.lower() for i in chat_res.issues)
    assert any("step 2" in i.lower() for i in chat_res.issues)

    bad_taste = CustomiseResult(
        summary=LocalizedText(en="Less sweet", hi="कम मीठा"),
        changes=[
            CustomiseChange(
                ingredient_id="ing_4",
                change="reduce",
                **{
                    "from": {"value": 0.75, "unit": "cup"},
                    "to": {"value": 0.5, "unit": "cup"},
                },
                reason=LocalizedText(en="Cut sugar", hi="चीनी कम करें"),
            )
        ],
    )
    assert evaluate_customise_result(bad_taste, recipe).passed is False

    bad_sub = SubstitutionResult(
        ingredient_id="ing_2",
        options=[
            SubstitutionOption(
                name=LocalizedText(en="Butter", hi="मक्खन"),
                quantity=Quantity(
                    value=3.0,
                    unit=Unit.tbsp,
                    qualifier=Qualifier.exact,
                    source=QuantitySource.audio,
                ),
                impact=LocalizedText(en="Rich flavour", hi="अच्छा स्वाद"),
            )
        ],
    )
    sub_res = evaluate_substitution_result(bad_sub, "ing_2")
    assert sub_res.passed is False
    assert len(sub_res.issues) >= 2


def test_t44_eval_cli_runs_on_json_files(tmp_path: Path, capsys) -> None:
    expected = make_halwa_recipe()
    exp_path = tmp_path / "expected.json"
    act_path = tmp_path / "actual.json"
    exp_path.write_text(
        json.dumps(expected.model_dump(mode="json", by_alias=True)),
        encoding="utf-8",
    )
    act_path.write_text(
        json.dumps(expected.model_dump(mode="json", by_alias=True)),
        encoding="utf-8",
    )

    code = eval_main(
        [
            "--expected",
            str(exp_path),
            "--actual",
            str(act_path),
            "--cue",
            "deeper orange",
        ]
    )
    out = capsys.readouterr().out
    assert code == 0
    assert "PASS" in out


def test_t44_fraction_label_consistency() -> None:
    import pytest

    fixture_path = (
        Path(__file__).resolve().parents[4]
        / "fixtures"
        / "output_recipe.json"
    )

    if not fixture_path.exists():
        pytest.skip("Recipe fixture pending branch integration")

    recipe = json.loads(
        fixture_path.read_text(encoding="utf-8")
    )

    uncertainty = next(
        u for u in recipe["uncertainties"]
        if u["id"] == "unc_3"
    )

    option = next(
        o for o in uncertainty["options"]
        if o["id"] == "opt_2"
    )

    assert option["value"]["value"] == 0.33
    assert option["value"]["unit"] == "cup"
    assert option["label"]["en"] == "⅓ cup"
    assert option["label"]["hi"] == "⅓ कप"
