
from fastapi import APIRouter, Depends, HTTPException

from app.core.device import get_device_id
from app.models.recipe import (
    Recipe,
    RecipeUpdate,
    RecipeProgress,
    ScaleRequest,
    ScaleResult
)
from app.services.recipe_service import (
    get_recipe,
    list_recipes,
    update_recipe,
    delete_recipe,
    get_recipe_progress,
    save_recipe_progress,
    scale_recipe
)
router = APIRouter(
    prefix="/api/v1/recipes",
    tags=["Recipes"]
)


# GET a recipe by ID
@router.get("/{recipe_id}", response_model=Recipe)
async def read_recipe(
    recipe_id: str,
    device_id: str = Depends(get_device_id)
):
    recipe = await get_recipe(
        recipe_id=recipe_id,
        device_id=device_id
    )

    if recipe is None:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "NOT_FOUND",
                "message": "Recipe not found"
            }
        )

    return recipe


# GET all recipes for the current device
@router.get("")
async def read_recipes(
    device_id: str = Depends(get_device_id)
):
    recipes = await list_recipes(device_id)

    items = []

    for recipe in recipes:
        items.append({
            "id": recipe["id"],
            "title": recipe["title"],
            "status": recipe["status"],
            "kind": recipe["kind"],
            "display_language": recipe["display_language"],
            "ingredient_count": len(recipe.get("ingredients", [])),
            "step_count": len(recipe.get("steps", [])),
            "has_video": False,
            "open_uncertainties": sum(
                1 for u in recipe.get("uncertainties", [])
                if u.get("state") == "open"
            ),
            "created_at": recipe["created_at"]
        })

    return {"items": items}


# PATCH a recipe
@router.patch("/{recipe_id}", response_model=Recipe)
async def edit_recipe(
    recipe_id: str,
    recipe_update: RecipeUpdate,
    device_id: str = Depends(get_device_id)
):
    try:
        recipe = await update_recipe(
            recipe_id=recipe_id,
            device_id=device_id,
            recipe_update=recipe_update
        )

        if recipe is None:
            raise HTTPException(
                status_code=404,
                detail={
                    "code": "NOT_FOUND",
                    "message": "Recipe not found"
                }
            )

        return recipe

    except ValueError as error:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "INGREDIENT_NOT_FOUND",
                "message": str(error)
            }
        )


# DELETE a recipe
@router.delete("/{recipe_id}", status_code=204)
async def remove_recipe(
    recipe_id: str,
    device_id: str = Depends(get_device_id)
):
    deleted = await delete_recipe(
        recipe_id=recipe_id,
        device_id=device_id
    )

    if not deleted:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "NOT_FOUND",
                "message": "Recipe not found"
            }
        )

    return None


# GET recipe cooking progress
@router.get("/{recipe_id}/progress", response_model=RecipeProgress)
async def read_recipe_progress(
    recipe_id: str,
    device_id: str = Depends(get_device_id)
):
    progress = await get_recipe_progress(
        recipe_id,
        device_id
    )

    if progress is None:
        raise HTTPException(
            status_code=404,
            detail="Recipe not found"
        )

    return progress


# PUT recipe cooking progress
@router.put("/{recipe_id}/progress", response_model=RecipeProgress)
async def update_recipe_progress(
    recipe_id: str,
    progress: RecipeProgress,
    device_id: str = Depends(get_device_id)
):
    result = await save_recipe_progress(
        recipe_id=recipe_id,
        device_id=device_id,
        progress_data=progress.model_dump()
    )

    if result is None:
        raise HTTPException(
            status_code=404,
            detail="Recipe not found"
        )

    return result

# POST recipe serving scaling
@router.post("/{recipe_id}/scale", response_model=ScaleResult)
async def scale_recipe_endpoint(
    recipe_id: str,
    request: ScaleRequest,
    device_id: str = Depends(get_device_id)
):
    result = await scale_recipe(
        recipe_id=recipe_id,
        device_id=device_id,
        servings=request.servings
    )

    if result is None:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "NOT_FOUND",
                "message": "Recipe not found"
            }
        )

    return result
