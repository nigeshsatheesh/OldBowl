from datetime import datetime, timezone
from app.core.database import database
from app.models.recipe import RecipeUpdate

async def create_recipe(recipe_data: dict):
    recipe_data["created_at"] = datetime.now(timezone.utc)
    recipe_data["updated_at"] = datetime.now(timezone.utc)

    await database.recipes.insert_one(recipe_data)

    return recipe_data


async def get_recipe(recipe_id: str, device_id: str):
    recipe = await database.recipes.find_one({
        "id": recipe_id,
        "device_id": device_id
    })

    return recipe

async def list_recipes(device_id: str):
    cursor = database.recipes.find(
        {"device_id": device_id}
    ).sort("created_at", -1)

    recipes = await cursor.to_list(length=None)

    return recipes


async def update_recipe(
    recipe_id: str,
    device_id: str,
    recipe_update: RecipeUpdate
):
    recipe = await database.recipes.find_one({
        "id": recipe_id,
        "device_id": device_id
    })

    if recipe is None:
        return None

    updates = recipe_update.model_dump(
        exclude_unset=True,
        exclude_none=True,
        mode="json"
    )

    overrides = recipe.get("user_overrides", [])

    # Update title, language and serving count
    for field in ["title", "display_language", "base_servings"]:
        if field in updates:
            old_value = recipe.get(field)
            new_value = updates[field]

            recipe[field] = new_value

            overrides.append({
                "field": field,
                "old_value": {"value": old_value},
                "new_value": {"value": new_value},
                "updated_at": datetime.now(timezone.utc)
            })

    # User-edited serving count is no longer assumed
    if "base_servings" in updates:
        recipe["base_servings_assumed"] = False

    # Update individual ingredients
    if "ingredients" in updates:
        for ingredient_id, changes in updates["ingredients"].items():

            ingredient = next(
                (
                    item for item in recipe.get("ingredients", [])
                    if item["id"] == ingredient_id
                ),
                None
            )

            if ingredient is None:
                raise ValueError(
                    f"Ingredient {ingredient_id} not found"
                )

            for field, new_value in changes.items():
                old_value = ingredient.get(field)

                ingredient[field] = new_value

                overrides.append({
                    "field": f"ingredients.{ingredient_id}.{field}",
                    "old_value": old_value,
                    "new_value": new_value,
                    "updated_at": datetime.now(timezone.utc)
                })

    recipe["user_overrides"] = overrides
    recipe["updated_at"] = datetime.now(timezone.utc)

    await database.recipes.update_one(
        {
            "id": recipe_id,
            "device_id": device_id
        },
        {
            "$set": {
                "title": recipe["title"],
                "display_language": recipe["display_language"],
                "base_servings": recipe["base_servings"],
                "base_servings_assumed": recipe["base_servings_assumed"],
                "ingredients": recipe["ingredients"],
                "user_overrides": recipe["user_overrides"],
                "updated_at": recipe["updated_at"]
            }
        }
    )

    return recipe


async def delete_recipe(
    recipe_id: str,
    device_id: str
):
    result = await database.recipes.delete_one({
        "id": recipe_id,
        "device_id": device_id
    })

    return result.deleted_count > 0


async def get_recipe_progress(
    recipe_id: str,
    device_id: str
):
    recipe = await database.recipes.find_one({
        "id": recipe_id,
        "device_id": device_id
    })

    if recipe is None:
        return None

    progress = await database.recipe_progress.find_one({
        "recipe_id": recipe_id,
        "device_id": device_id
    })

    if progress is None:
        return {
            "servings": recipe["base_servings"],
            "checked_ingredient_ids": [],
            "current_step_id": None
        }

    return {
        "servings": progress["servings"],
        "checked_ingredient_ids": progress.get(
            "checked_ingredient_ids", []
        ),
        "current_step_id": progress.get("current_step_id")
    }


async def save_recipe_progress(
    recipe_id: str,
    device_id: str,
    progress_data: dict
):
    recipe = await database.recipes.find_one({
        "id": recipe_id,
        "device_id": device_id
    })

    if recipe is None:
        return None

    await database.recipe_progress.update_one(
        {
            "recipe_id": recipe_id,
            "device_id": device_id
        },
        {
            "$set": progress_data
        },
        upsert=True
    )

    return progress_data

async def scale_recipe(
    recipe_id: str,
    device_id: str,
    servings: int
):
    # 1. Find the recipe
    recipe = await database.recipes.find_one({
        "id": recipe_id,
        "device_id": device_id
    })

    if recipe is None:
        return None

    # 2. Get original serving count
    base_servings = recipe["base_servings"]

    if base_servings <= 0:
        raise ValueError("Base servings must be greater than zero")

    # 3. Calculate scaling factor
    factor = servings / base_servings

    scaled_ingredients = []

    # 4. Scale each ingredient
    for ingredient in recipe.get("ingredients", []):

        quantity = ingredient["quantity"].copy()

        value = quantity.get("value")
        qualifier = quantity.get("qualifier")
        unit = quantity.get("unit")

        display_hint = None

        # Do not invent or scale vague/missing quantities
        if (
            value is None
            or qualifier in ["vague", "missing"]
            or unit == "to_taste"
        ):
            display_hint = "adjust_to_taste"

        else:
            quantity["value"] = value * factor

        scaled_ingredients.append({
            "id": ingredient["id"],
            "quantity": quantity,
            "display_hint": display_hint
        })

    # 5. Return calculated result
    return {
        "servings": servings,
        "base_servings": base_servings,
        "base_servings_assumed": recipe.get(
            "base_servings_assumed", False
        ),
        "ingredients": scaled_ingredients
    }
