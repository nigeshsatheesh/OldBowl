from fastapi import APIRouter, Depends, HTTPException

from app.core.device import get_device_id
from app.models.translation import (
    TranslationRequest,
    TranslationResponse
)
from app.services.recipe_service import get_recipe
from app.services.translation_service import translate_text

router = APIRouter(
    prefix="/api/v1/recipes",
    tags=["Translation"]
)


@router.post("/{recipe_id}/translate")
async def translate_recipe(
    recipe_id: str,
    request: TranslationRequest,
    device_id: str = Depends(get_device_id)
):
    recipe = await get_recipe(recipe_id, device_id)

    if recipe is None:
        raise HTTPException(
            status_code=404,
            detail="Recipe not found"
        )

    target = request.target_language.value

    if target == recipe.get("display_language"):
        raise HTTPException(
            status_code=400,
            detail="Recipe is already in the requested language"
        )

    translated = {
        "id": recipe["id"],
        "title": recipe.get("title", {}).copy(),
        "summary": (
            recipe["summary"].copy()
            if recipe.get("summary") else None
        ),
        "ingredients": [],
        "steps": [],
        "target_language": target
    }

    count = 0

    def translate_value(value):
        nonlocal count

        if not value:
            return value

        result = translate_text(value, target)
        count += 1
        return result

    try:
        translated["title"][target] = translate_value(
            recipe.get("title", {}).get(
                recipe.get("display_language")
            )
        )

        if translated["summary"]:
            translated["summary"][target] = translate_value(
                recipe.get("summary", {}).get(
                    recipe.get("display_language")
                )
            )

        for ingredient in recipe.get("ingredients", []):
            item = ingredient.copy()
            item["name"] = item.get("name", {}).copy()

            item["name"][target] = translate_value(
                ingredient.get("name", {}).get(
                    recipe.get("display_language")
                )
            )

            if item.get("note"):
                item["note"] = item["note"].copy()
                item["note"][target] = translate_value(
                    ingredient["note"].get(
                        recipe.get("display_language")
                    )
                )

            translated["ingredients"].append(item)

        for step in recipe.get("steps", []):
            item = step.copy()
            item["text"] = item.get("text", {}).copy()

            item["text"][target] = translate_value(
                step.get("text", {}).get(
                    recipe.get("display_language")
                )
            )

            if item.get("cue"):
                item["cue"] = item["cue"].copy()
                item["cue"][target] = translate_value(
                    step["cue"].get(
                        recipe.get("display_language")
                    )
                )

            translated["steps"].append(item)

    except Exception as exc:
        raise HTTPException(
            status_code=502,
            detail=f"Translation failed: {str(exc)}"
        )

    return {
        "recipe": translated,
        "translated_fields": count,
        "message": "Recipe translated successfully"
    }