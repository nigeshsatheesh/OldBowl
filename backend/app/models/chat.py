
from typing import Literal

from pydantic import BaseModel, Field

from .recipe import LocalizedText, Quantity


class ChatMessage(BaseModel):
    id: str
    role: Literal["user", "assistant"]
    text: str
    photo_s3_key: str | None = None
    quick_replies: list[str] = Field(default_factory=list)
    at: str


class PhotoFeedback(BaseModel):
    on_track: bool | None = None
    matched_step_id: str | None = None
    observations: list[LocalizedText] = Field(default_factory=list)
    advice: LocalizedText | None = None


class ChatReply(BaseModel):
    session_id: str
    message_id: str
    reply: LocalizedText
    quick_replies: list[LocalizedText] = Field(default_factory=list)
    photo_feedback: PhotoFeedback | None = None


class CustomiseChange(BaseModel):
    ingredient_id: str
    change: Literal["reduce", "increase", "swap", "add", "remove"]
    from_: dict | None = Field(default=None, alias="from")
    to: dict | None = None
    reason: LocalizedText


class CustomiseResult(BaseModel):
    summary: LocalizedText
    changes: list[CustomiseChange] = Field(default_factory=list)
    apply_hint: str


class SubstitutionOption(BaseModel):
    name: LocalizedText
    quantity: Quantity
    impact: LocalizedText


class SubstitutionResult(BaseModel):
    ingredient_id: str
    options: list[SubstitutionOption] = Field(default_factory=list)
