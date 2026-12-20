
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field

from .enums import (
    Language,
    RecipeStatus,
    RecipeKind,
    Unit,
    Qualifier,
    QuantitySource,
    CueType,
    Stage,
    UncertaintyType,
    UncertaintyState,
)


# 1. Localized text
class LocalizedText(BaseModel):
    en: str | None = None
    hi: str | None = None

class QuantityValue(BaseModel):
    value: float | None = None
    unit: Unit
    
# 2. Quantity model
class Quantity(BaseModel):
    value: float | None = None
    unit: Unit
    qualifier: Qualifier
    source: QuantitySource
    vague_text: str | None = None


# 3. Ingredient model
class Ingredient(BaseModel):
    id: str
    name: LocalizedText
    quantity: Quantity
    raw_phrase: str
    note: LocalizedText | None = None
    timestamp_s: float | None = None
    optional: bool = False
    uncertainty_ids: list[str] = Field(default_factory=list)


# 4. Recipe step
class Step(BaseModel):
    id: str
    order: int
    text: LocalizedText
    cue: LocalizedText | None = None
    cue_type: CueType | None = None
    stage: Stage
    start_s: float | None = None
    end_s: float | None = None
    ingredient_ids: list[str] = Field(default_factory=list)
    uncertainty_ids: list[str] = Field(default_factory=list)


# 5. Suggested quantity value
class OptionValue(BaseModel):
    value: float | None = None
    unit: Unit


# 6. Uncertainty option
class UncertaintyOption(BaseModel):
    id: str
    label: LocalizedText
    value: OptionValue | None = None
    source: QuantitySource


# 7. Uncertainty target
class UncertaintyTarget(BaseModel):
    kind: Literal["ingredient", "step"]
    id: str


# 8. Evidence supporting uncertainty
class UncertaintyEvidence(BaseModel):
    segment_id: str | None = None
    timestamp_s: float | None = None
    frame_t_s: float | None = None


# 9. Resolution details
class UncertaintyResolution(BaseModel):
    option_id: str | None = None
    custom: OptionValue | None = None
    resolved_at: datetime | None = None


# 10. Complete uncertainty model
class Uncertainty(BaseModel):
    id: str
    type: UncertaintyType
    state: UncertaintyState = UncertaintyState.open
    target: UncertaintyTarget
    question: LocalizedText
    options: list[UncertaintyOption] = Field(default_factory=list)
    evidence: UncertaintyEvidence = Field(
        default_factory=UncertaintyEvidence
    )
    resolution: UncertaintyResolution | None = None


# 11. Transcript segment
class TranscriptSegment(BaseModel):
    id: str
    start_s: float
    end_s: float
    text: str
    confidence: float | None = None
    translations: LocalizedText | None = None


# 12. Complete transcript
class Transcript(BaseModel):
    language_code: str
    text: str
    segments: list[TranscriptSegment] = Field(default_factory=list)

class EstimatedQuantity(BaseModel):
    ingredient_id: str
    text: str

# 13. Video frame
class Frame(BaseModel):
    t_s: float
    s3_key: str
    stage: Stage | None = None
    observed_ingredients: list[str] = Field(default_factory=list)
    estimated_quantities: list[dict] = Field(default_factory=list)


# 14. Media information
class Media(BaseModel):
    audio_s3_key: str
    clean_audio_s3_key: str | None = None
    video_s3_key: str | None = None
    duration_s: float | None = None
    frames: list[Frame] = Field(default_factory=list)
    captions: dict[str, str] = Field(default_factory=dict)


# 15. User override
class UserOverride(BaseModel):
    ingredient_id: str
    field: Literal["quantity"]
    value: Quantity
    at: datetime


# 16. Main Recipe model
class Recipe(BaseModel):
    id: str
    device_id: str

    kind: RecipeKind
    parent_recipe_ids: list[str] = Field(default_factory=list)
    status: RecipeStatus

    title: LocalizedText
    summary: LocalizedText | None = None

    source_language: Language
    display_language: Language

    base_servings: int
    base_servings_assumed: bool = False

    media: Media | None = None
    transcript: Transcript | None = None

    ingredients: list[Ingredient] = Field(default_factory=list)
    steps: list[Step] = Field(default_factory=list)
    uncertainties: list[Uncertainty] = Field(default_factory=list)

    user_overrides: list[UserOverride] = Field(default_factory=list)

    created_at: datetime
    updated_at: datetime


# 17. Recipe summary
class RecipeSummary(BaseModel):
    id: str
    title: LocalizedText
    status: RecipeStatus
    kind: RecipeKind
    display_language: Language

    ingredient_count: int
    step_count: int
    has_video: bool
    open_uncertainties: int

    created_at: datetime


# 18. Ingredient update model
class IngredientUpdate(BaseModel):
    name: LocalizedText | None = None
    quantity: Quantity | None = None
    note: LocalizedText | None = None


# 19. Recipe update model
class RecipeUpdate(BaseModel):
    title: LocalizedText | None = None
    display_language: Language | None = None
    base_servings: int | None = Field(default=None, gt=0)
    ingredients: dict[str, IngredientUpdate] | None = None


# 20. Recipe progress model
class RecipeProgress(BaseModel):
    servings: int = Field(gt=0)
    checked_ingredient_ids: list[str] = Field(default_factory=list)
    current_step_id: str | None = None


# 21. Recipe scaling request
class ScaleRequest(BaseModel):
    servings: int = Field(gt=0)


# 22. Scaled ingredient
class ScaledIngredient(BaseModel):
    id: str
    quantity: Quantity
    display_hint: Literal["adjust_to_taste"] | None = None


# 23. Recipe scaling result
class ScaleResult(BaseModel):
    servings: int
    base_servings: int
    base_servings_assumed: bool
    ingredients: list[ScaledIngredient] = Field(default_factory=list)
