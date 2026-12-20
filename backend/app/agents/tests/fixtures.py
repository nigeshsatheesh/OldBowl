"""Clearly identified test mocks/fixtures matching backend-schema.md §3.2 & §9.

Temporary standalone fixture until MP merges ``fixtures/expected_recipe.json``.
"""

from __future__ import annotations

from backend.app.agents.contracts import (
    ChatMessage,
    CueType,
    Ingredient,
    LocalizedText,
    Qualifier,
    Quantity,
    QuantitySource,
    Recipe,
    RecipeKind,
    RecipeStatus,
    Stage,
    Step,
    Uncertainty,
    UncertaintyOption,
    UncertaintyState,
    UncertaintyType,
    Unit,
    UserPreferences,
)


def make_halwa_recipe() -> Recipe:
    """Golden-path Dadi's Gajar ka Halwa recipe for unit tests."""
    return Recipe(
        id="65f0a1b2c3d4e5f6a7b8c9d0",
        device_id="dev-test-uuid",
        kind=RecipeKind.recorded,
        status=RecipeStatus.needs_review,
        title=LocalizedText(
            en="Dadi's Gajar ka Halwa",
            hi="दादी का गाजर का हलवा",
        ),
        source_language="hi",
        display_language="en",
        base_servings=4,
        base_servings_assumed=True,
        ingredients=[
            Ingredient(
                id="ing_1",
                name=LocalizedText(en="Carrots, grated", hi="गाजर, कद्दूकस की हुई"),
                quantity=Quantity(
                    value=1.0,
                    unit=Unit.kg,
                    qualifier=Qualifier.exact,
                    source=QuantitySource.audio,
                ),
                raw_phrase="ek kilo gajar kaddukas kar lo",
                note=LocalizedText(en=None, hi=None),
                timestamp_s=3.1,
            ),
            Ingredient(
                id="ing_2",
                name=LocalizedText(en="Ghee", hi="घी"),
                quantity=Quantity(
                    value=3.0,
                    unit=Unit.tbsp,
                    qualifier=Qualifier.exact,
                    source=QuantitySource.audio,
                ),
                raw_phrase="teen chammach ghee garam karo",
                timestamp_s=8.0,
            ),
            Ingredient(
                id="ing_3",
                name=LocalizedText(en="Milk", hi="दूध"),
                quantity=Quantity(
                    value=1.0,
                    unit=Unit.l,
                    qualifier=Qualifier.exact,
                    source=QuantitySource.audio,
                ),
                raw_phrase="ek litre doodh daalo",
                timestamp_s=72.0,
            ),
            Ingredient(
                id="ing_4",
                name=LocalizedText(en="Sugar", hi="चीनी"),
                quantity=Quantity(
                    value=None,
                    unit=Unit.to_taste,
                    qualifier=Qualifier.vague,
                    source=QuantitySource.audio,
                    vague_text="thoda sa",
                ),
                raw_phrase="cheeni thoda sa daalo, chakh ke dekhna",
                note=LocalizedText(
                    en="Dadi said 'thoda sa' — confirm amount",
                    hi="दादी ने 'थोड़ा सा' कहा — मात्रा पक्की करें",
                ),
                timestamp_s=92.4,
                uncertainty_ids=["unc_1"],
            ),
            Ingredient(
                id="ing_5",
                name=LocalizedText(en="Cardamom", hi="इलायची"),
                quantity=Quantity(
                    value=None,
                    unit=Unit.to_taste,
                    qualifier=Qualifier.missing,
                    source=QuantitySource.audio,
                ),
                raw_phrase="elaichi kootkar daal do",
                timestamp_s=105.0,
                uncertainty_ids=["unc_2"],
            ),
            Ingredient(
                id="ing_6",
                name=LocalizedText(en="Cashews and almonds", hi="काजू-बादाम"),
                quantity=Quantity(
                    value=None,
                    unit=Unit.handful,
                    qualifier=Qualifier.vague,
                    source=QuantitySource.audio,
                    vague_text="ek mutthi",
                ),
                raw_phrase="aakhir mein ek mutthi kaju-badam",
                timestamp_s=120.0,
                uncertainty_ids=["unc_3"],
            ),
        ],
        steps=[
            Step(
                id="step_1",
                order=1,
                text=LocalizedText(
                    en="Grate the carrots.",
                    hi="गाजर को कद्दूकस करें।",
                ),
                stage=Stage.prep,
                start_s=3.0,
                end_s=12.0,
                ingredient_ids=["ing_1"],
            ),
            Step(
                id="step_2",
                order=2,
                text=LocalizedText(
                    en="Heat ghee in a kadhai and sauté the grated carrots.",
                    hi="कढ़ाई में घी गर्म करें और कद्दूकस गाजर भूनिए।",
                ),
                cue=LocalizedText(
                    en="Keep sautéing until the carrots turn a deeper orange and the raw smell is gone — only then add the milk.",
                    hi="गाजर का रंग गहरा होने और कच्ची खुशबू जाने तक भूनिए — तभी दूध डालिए।",
                ),
                cue_type=CueType.visual,
                stage=Stage.saute,
                start_s=28.0,
                end_s=71.5,
                ingredient_ids=["ing_1", "ing_2"],
            ),
            Step(
                id="step_3",
                order=3,
                text=LocalizedText(
                    en="Add milk and simmer on low heat.",
                    hi="दूध डालकर धीमी आँच पर पकने दें।",
                ),
                stage=Stage.simmer,
                start_s=72.0,
                end_s=91.0,
                ingredient_ids=["ing_3"],
            ),
            Step(
                id="step_4",
                order=4,
                text=LocalizedText(
                    en="Add sugar and crushed cardamom.",
                    hi="चीनी और कुटी इलायची डालें।",
                ),
                stage=Stage.season,
                start_s=92.0,
                end_s=112.0,
                ingredient_ids=["ing_4", "ing_5"],
            ),
            Step(
                id="step_5",
                order=5,
                text=LocalizedText(
                    en="Add nuts and finish cooking.",
                    hi="मेवे डालकर पकाना पूरा करें।",
                ),
                cue=LocalizedText(
                    en="Milk is absorbed and ghee leaves the sides of the pan.",
                    hi="दूध सूख जाए और घी किनारे छोड़ने लगे।",
                ),
                cue_type=CueType.visual,
                stage=Stage.finish,
                start_s=113.0,
                end_s=164.0,
                ingredient_ids=["ing_6"],
            ),
        ],
        uncertainties=[
            Uncertainty(
                id="unc_1",
                type=UncertaintyType.vague_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_4"},
                question=LocalizedText(
                    en="Dadi said 'thoda sa' sugar. How much did she add?",
                    hi="दादी ने 'थोड़ा सा' चीनी कहा। उन्होंने कितनी डाली?",
                ),
                options=[
                    UncertaintyOption(
                        id="opt_1",
                        label=LocalizedText(en="½ cup", hi="½ कप"),
                        value={"value": 0.5, "unit": "cup"},
                        source=QuantitySource.agent_suggestion,
                    ),
                    UncertaintyOption(
                        id="opt_2",
                        label=LocalizedText(en="Keep 'to taste'", hi="स्वादानुसार रखें"),
                        value={"value": None, "unit": "to_taste"},
                        source=QuantitySource.user,
                    ),
                ],
            ),
            Uncertainty(
                id="unc_2",
                type=UncertaintyType.missing_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_5"},
                question=LocalizedText(
                    en="How much cardamom should be added?",
                    hi="इलायची कितनी डालनी है?",
                ),
            ),
            Uncertainty(
                id="unc_3",
                type=UncertaintyType.vague_quantity,
                state=UncertaintyState.open,
                target={"kind": "ingredient", "id": "ing_6"},
                question=LocalizedText(
                    en="How many nuts are in 'ek mutthi'?",
                    hi="'एक मुट्ठी' में कितने मेवे हैं?",
                ),
            ),
        ],
    )


def make_sample_history() -> list[ChatMessage]:
    return [
        ChatMessage(
            id="msg_1",
            role="user",
            text="Why wait before adding milk?",
            at="2026-12-20T02:00:00Z",
        ),
        ChatMessage(
            id="msg_2",
            role="assistant",
            text="In Step 2, sauté the carrots until they turn deeper orange and lose their raw smell before adding milk.",
            quick_replies=["Scale to 8 servings"],
            at="2026-12-20T02:00:05Z",
        ),
    ]


def make_sample_preferences() -> UserPreferences:
    return UserPreferences(
        taste_text="Less sweet please",
        sweetness="low",
        spice="medium",
        avoid=["peanuts"],
    )
