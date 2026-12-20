
from enum import Enum


class RecipeStatus(str, Enum):
    processing = "processing"
    needs_review = "needs_review"
    ready = "ready"
    failed = "failed"


class RecipeKind(str, Enum):
    recorded = "recorded"
    combined = "combined"


class JobStatus(str, Enum):
    queued = "queued"
    running = "running"
    succeeded = "succeeded"
    failed = "failed"


class JobStage(str, Enum):
    queued = "queued"
    uploaded = "uploaded"
    denoising = "denoising"
    transcribing = "transcribing"
    extracting = "extracting"
    detecting_uncertainty = "detecting_uncertainty"
    verifying_video = "verifying_video"
    translating = "translating"
    finalising = "finalising"
    done = "done"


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


class Language(str, Enum):
    en = "en"
    hi = "hi"
