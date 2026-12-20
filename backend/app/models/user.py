
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class UserPreferences(BaseModel):
    taste_text: str | None = None

    sweetness: Literal["low", "medium", "high"] | None = None
    spice: Literal["low", "medium", "high"] | None = None

    avoid: list[str] = Field(default_factory=list)


class User(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    device_id: str = Field(alias="_id")

    language: Literal["en", "hi"] = "en"

    preferences: UserPreferences = Field(
        default_factory=UserPreferences
    )

    created_at: datetime
    updated_at: datetime


class UserUpdate(BaseModel):
    language: Literal["en", "hi"] | None = None
    preferences: UserPreferences | None = None
