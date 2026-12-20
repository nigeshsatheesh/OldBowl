from pydantic import BaseModel, Field
from app.models.enums import Language


class TranslationRequest(BaseModel):
    recipe_id: str
    target_language: Language


class TranslationResponse(BaseModel):
    recipe_id: str
    target_language: Language
    translated_fields: int
    message: str