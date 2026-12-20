"""Schema-aligned Pydantic v2 contracts for Old Bowl agents.

Source of truth: ``project-documents/backend-schema.md`` (v1.2).

Integration note:
    Teammate BE task T-02 owns ``backend/app/models/``. Because that directory
    is not yet merged on this branch, this module defines the exact contract
    subset needed by ``CookingChatAgent`` (T-28) and future agent tasks.
    Once ``app.models`` is merged, prefer importing the shared models directly
    from there after confirming field-by-field parity with ``backend-schema.md``.
"""

from __future__ import annotations

from enum import Enum
from typing import Any, Literal

from pydantic import AliasChoices, BaseModel, ConfigDict, Field

LanguageCode = Literal["en", "hi"]


class RecipeStatus(str, Enum):
    processing = "processing"
    needs_review = "needs_review"
    ready = "ready"
    failed = "failed"


class RecipeKind(str, Enum):
    recorded = "recorded"
    combined = "combined"


class Unit(str, Enum):
    tsp = "tsp"
    tbsp = "tbsp"
    cup = "cup"
    ml = "ml"
    l = "l"
    g = "g"
    kg = "kg"
    piece = "piece"
    pinch = "pinch"
    handful = "handful"
    to_taste = "to_taste"
    other = "other"


class Qualifier(str, Enum):
    exact = "exact"
    approx = "approx"
    vague = "vague"
    missing = "missing"


class QuantitySource(str, Enum):
    audio = "audio"
    video = "video"
    user = "user"
    agent_suggestion = "agent_suggestion"


class CueType(str, Enum):
    visual = "visual"
    smell = "smell"
    sound = "sound"
    texture = "texture"
    time = "time"
    other = "other"


class Stage(str, Enum):
    prep = "prep"
    heat = "heat"
    saute = "saute"
    add_liquid = "add_liquid"
    simmer = "simmer"
    reduce = "reduce"
    season = "season"
    finish = "finish"
    serve = "serve"
    other = "other"


class UncertaintyType(str, Enum):
    missing_quantity = "missing_quantity"
    vague_quantity = "vague_quantity"
    unclear_step = "unclear_step"
    inconsistency = "inconsistency"
    audio_video_mismatch = "audio_video_mismatch"


class UncertaintyState(str, Enum):
    open = "open"
    resolved = "resolved"
    skipped = "skipped"


class LocalizedText(BaseModel):
    """Localized string pair: English canonical, Hindi in Devanagari."""

    en: str | None = None
    hi: str | None = None

    def for_lang(self, language: LanguageCode) -> str:
        """Return text for requested language, falling back to English."""
        if language == "hi" and self.hi:
            return self.hi
        return self.en or self.hi or ""


class Quantity(BaseModel):
    """Ingredient quantity preserving qualifier and provenance."""

    value: float | None = None
    unit: Unit = Unit.to_taste
    qualifier: Qualifier = Qualifier.exact
    source: QuantitySource = QuantitySource.audio
    vague_text: str | None = None


class Ingredient(BaseModel):
    id: str
    name: LocalizedText
    quantity: Quantity
    raw_phrase: str | None = None
    note: LocalizedText | None = None
    timestamp_s: float | None = None
    optional: bool = False
    uncertainty_ids: list[str] = Field(default_factory=list)


class Step(BaseModel):
    id: str
    order: int
    text: LocalizedText
    cue: LocalizedText | None = None
    cue_type: CueType | None = None
    stage: Stage = Stage.other
    start_s: float | None = None
    end_s: float | None = None
    ingredient_ids: list[str] = Field(default_factory=list)
    uncertainty_ids: list[str] = Field(default_factory=list)


class UncertaintyOption(BaseModel):
    id: str
    label: LocalizedText
    value: dict[str, Any]
    source: QuantitySource


class Uncertainty(BaseModel):
    id: str
    type: UncertaintyType
    state: UncertaintyState = UncertaintyState.open
    target: dict[str, str]
    question: LocalizedText
    options: list[UncertaintyOption] = Field(default_factory=list)
    evidence: dict[str, Any] | None = None
    resolution: dict[str, Any] | None = None


class TranscriptSegment(BaseModel):
    id: str
    start_s: float
    end_s: float
    text: str
    confidence: float
    translations: dict[str, str | None] = Field(default_factory=dict)


class Transcript(BaseModel):
    language_code: str
    text: str
    segments: list[TranscriptSegment] = Field(default_factory=list)


class Frame(BaseModel):
    t_s: float
    s3_key: str
    stage: Stage = Stage.other
    observed_ingredients: list[str] = Field(default_factory=list)
    estimated_quantities: list[dict[str, Any]] = Field(default_factory=list)


class Media(BaseModel):
    audio_s3_key: str | None = None
    clean_audio_s3_key: str | None = None
    video_s3_key: str | None = None
    duration_s: float | None = None
    frames: list[Frame] = Field(default_factory=list)
    captions: dict[str, str | None] = Field(default_factory=dict)


class Recipe(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    id: str = Field(
        validation_alias=AliasChoices("id", "_id"),
        serialization_alias="id",
    )
    device_id: str = ""
    kind: RecipeKind = RecipeKind.recorded
    parent_recipe_ids: list[str] = Field(default_factory=list)
    status: RecipeStatus = RecipeStatus.needs_review
    title: LocalizedText
    summary: LocalizedText | None = None
    source_language: LanguageCode = "en"
    display_language: LanguageCode = "en"
    base_servings: int = Field(default=4, ge=1)
    base_servings_assumed: bool = True
    media: Media | None = None
    transcript: Transcript | None = None
    ingredients: list[Ingredient] = Field(default_factory=list)
    steps: list[Step] = Field(default_factory=list)
    uncertainties: list[Uncertainty] = Field(default_factory=list)
    user_overrides: list[dict[str, Any]] = Field(default_factory=list)
    created_at: str | None = None
    updated_at: str | None = None


class UserPreferences(BaseModel):
    taste_text: str | None = None
    sweetness: Literal["low", "medium", "high"] | None = None
    spice: Literal["low", "medium", "high"] | None = None
    avoid: list[str] = Field(default_factory=list)


class ChatMessage(BaseModel):
    id: str
    role: Literal["user", "assistant"]
    text: str
    photo_s3_key: str | None = None
    quick_replies: list[str] | None = None
    at: str


class PhotoFeedback(BaseModel):
    """Structured feedback from comparing a dish photo with a recipe step."""

    on_track: bool | None = None
    matched_step_id: str | None = None
    observations: list[LocalizedText] = Field(default_factory=list)
    advice: LocalizedText


class ChatReply(BaseModel):
    """Response payload for ``POST /api/v1/recipes/{id}/chat``."""

    session_id: str
    message_id: str
    reply: LocalizedText
    quick_replies: list[LocalizedText] = Field(default_factory=list)
    photo_feedback: PhotoFeedback | None = None


class ScaledIngredient(BaseModel):
    id: str
    quantity: Quantity
    display_hint: Literal["adjust_to_taste"] | None = None


class ScaleResult(BaseModel):
    """Response payload for ``POST /api/v1/recipes/{id}/scale``."""

    servings: int = Field(ge=1)
    base_servings: int = Field(ge=1)
    base_servings_assumed: bool
    ingredients: list[ScaledIngredient]


class CustomiseChange(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    ingredient_id: str
    change: Literal["reduce", "increase", "swap", "add", "remove"]
    from_quantity: dict[str, Any] | None = Field(default=None, alias="from")
    to_quantity: dict[str, Any] | None = Field(default=None, alias="to")
    reason: LocalizedText


class CustomiseResult(BaseModel):
    """Response payload for ``POST /api/v1/recipes/{id}/customise``."""

    summary: LocalizedText
    changes: list[CustomiseChange] = Field(default_factory=list)
    apply_hint: str = "PATCH /recipes/{id}"


class SubstitutionOption(BaseModel):
    name: LocalizedText
    quantity: Quantity
    impact: LocalizedText


class SubstitutionResult(BaseModel):
    """Response payload for ``POST /api/v1/recipes/{id}/substitutions``."""

    ingredient_id: str
    options: list[SubstitutionOption] = Field(default_factory=list)
