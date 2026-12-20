"""Pydantic v2 models and enums mirroring backend-schema.md §2, §3.2, and §7."""

from __future__ import annotations

from datetime import datetime
from enum import Enum
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field


# ---------------------------------------------------------------------------
# Enums (backend-schema.md §2)
# ---------------------------------------------------------------------------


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


# ---------------------------------------------------------------------------
# Shared & nested models (backend-schema.md §1, §3.2, §7)
# ---------------------------------------------------------------------------


class LocalizedText(BaseModel):
    en: str
    hi: str | None = None


class QuantityValue(BaseModel):
    value: float | None = None
    unit: Unit


class Quantity(BaseModel):
    value: float | None = None
    unit: Unit
    qualifier: Qualifier
    source: QuantitySource = QuantitySource.audio
    vague_text: str | None = None


class Ingredient(BaseModel):
    id: str
    name: LocalizedText
    quantity: Quantity
    raw_phrase: str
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


class UncertaintyTarget(BaseModel):
    kind: Literal["ingredient", "step"]
    id: str


class UncertaintyEvidence(BaseModel):
    segment_id: str | None = None
    timestamp_s: float | None = None
    frame_t_s: float | None = None


class UncertaintyResolution(BaseModel):
    option_id: str | None = None
    custom: QuantityValue | None = None
    resolved_at: datetime


class UncertaintyOption(BaseModel):
    id: str
    label: LocalizedText
    value: QuantityValue | None = None
    source: QuantitySource = QuantitySource.agent_suggestion


class Uncertainty(BaseModel):
    id: str
    type: UncertaintyType
    state: UncertaintyState = UncertaintyState.open
    target: UncertaintyTarget
    question: LocalizedText
    options: list[UncertaintyOption] = Field(default_factory=list)
    evidence: UncertaintyEvidence = Field(default_factory=UncertaintyEvidence)
    resolution: UncertaintyResolution | None = None


class TranscriptSegment(BaseModel):
    id: str
    start_s: float
    end_s: float
    text: str
    confidence: float = Field(ge=0.0, le=1.0)
    translations: LocalizedText | None = None


class Transcript(BaseModel):
    language_code: str
    text: str
    segments: list[TranscriptSegment] = Field(default_factory=list)


class EstimatedQuantity(BaseModel):
    ingredient_id: str
    text: str


class Frame(BaseModel):
    t_s: float
    s3_key: str
    stage: Stage | None = None
    observed_ingredients: list[str] = Field(default_factory=list)
    estimated_quantities: list[EstimatedQuantity] = Field(default_factory=list)


class Media(BaseModel):
    audio_s3_key: str | None = None
    clean_audio_s3_key: str | None = None
    video_s3_key: str | None = None
    duration_s: float | None = None
    frames: list[Frame] = Field(default_factory=list)
    captions: dict[str, str | None] = Field(default_factory=dict)


class UserOverride(BaseModel):
    ingredient_id: str
    field: str
    value: Any
    at: datetime


class Recipe(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    id: str | None = Field(default=None, alias="_id")
    device_id: str
    kind: RecipeKind = RecipeKind.recorded
    parent_recipe_ids: list[str] = Field(default_factory=list)
    status: RecipeStatus = RecipeStatus.processing
    title: LocalizedText
    summary: LocalizedText | None = None
    source_language: Literal["en", "hi"] = "hi"
    display_language: Literal["en", "hi"] = "en"
    base_servings: int = Field(default=4, ge=1)
    base_servings_assumed: bool = True
    media: Media | None = None
    transcript: Transcript | None = None
    ingredients: list[Ingredient] = Field(default_factory=list)
    steps: list[Step] = Field(default_factory=list)
    uncertainties: list[Uncertainty] = Field(default_factory=list)
    user_overrides: list[UserOverride] = Field(default_factory=list)
    created_at: datetime | None = None
    updated_at: datetime | None = None
