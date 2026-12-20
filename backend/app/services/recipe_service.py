
from datetime import datetime, timezone

from app.core.database import database
from app.models.recipe import RecipeUpdate


def utc_now():
    return datetime.now(timezone.utc)


async def create_recipe(recipe_data: dict):
    now = utc_now()

    recipe_data["created_at"] = now
    recipe_data["updated_at"] = now

    await database.recipes.insert_one(recipe_data)

    return recipe_data


async def get_recipe(recipe_id: str, device_id: str):
    return await database.recipes.find_one({
        "id": recipe_id,
        "device_id": device_id
    })


async def list_recipes(device_id: str):
    cursor = database.recipes.find(
        {"device_id": device_id}
    ).sort("created_at", -1)

    return await cursor.to_list(length=None)


async def update_recipe(
    recipe_id: str,
    device_id: str,
    recipe_update: RecipeUpdate
):
    recipe = await get_recipe(recipe_id, device_id)

    if recipe is None:
        return None

    updates = recipe_update.model_dump(
        exclude_unset=True,
        exclude_none=True,
        mode="json"
    )

    overrides = recipe.get("user_overrides", [])

    for field in ["title", "display_language", "base_servings"]:
        if field in updates:
            recipe[field] = updates[field]

    if "base_servings" in updates:
        recipe["base_servings_assumed"] = False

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
                ingredient[field] = new_value

                # UserOverride currently supports quantity edits only.
                if field == "quantity":
                    overrides.append({
                        "ingredient_id": ingredient_id,
                        "field": "quantity",
                        "value": new_value,
                        "at": utc_now()
                    })

    recipe["user_overrides"] = overrides
    recipe["updated_at"] = utc_now()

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
                "base_servings_assumed": recipe.get(
                    "base_servings_assumed", False
                ),
                "ingredients": recipe.get("ingredients", []),
                "user_overrides": overrides,
                "updated_at": recipe["updated_at"]
            }
        }
    )

    return recipe


async def resolve_uncertainty(
    recipe_id: str,
    device_id: str,
    uncertainty_id: str,
    action: str,
    option_id: str | None = None,
    custom: dict | None = None
):
    recipe = await get_recipe(recipe_id, device_id)

    if recipe is None:
        return None

    uncertainty = next(
        (
            item for item in recipe.get("uncertainties", [])
            if item["id"] == uncertainty_id
        ),
        None
    )

    if uncertainty is None:
        raise ValueError("Uncertainty not found")

    if uncertainty.get("state") != "open":
        raise ValueError("Uncertainty has already been handled")

    now = utc_now()

    if action == "skip":
        uncertainty["state"] = "skipped"
        uncertainty["resolution"] = None

    elif action == "resolve":
        selected_quantity = None
        selected_source = None
        selected_option_id = None

        if option_id is not None:
            selected_option = next(
                (
                    option for option in uncertainty.get("options", [])
                    if option["id"] == option_id
                ),
                None
            )

            if selected_option is None:
                raise ValueError("Invalid uncertainty option")

            selected_quantity = selected_option["value"]
            selected_source = selected_option["source"]
            selected_option_id = option_id

        elif custom is not None:
            selected_quantity = custom
            selected_source = "user"

        else:
            raise ValueError(
                "Select an option or provide a custom quantity"
            )

        target = uncertainty.get("target", {})

        if target.get("kind") == "ingredient":
            ingredient = next(
                (
                    item for item in recipe.get("ingredients", [])
                    if item["id"] == target.get("id")
                ),
                None
            )

            if ingredient is None:
                raise ValueError("Target ingredient not found")

            value = selected_quantity.get("value")
            qualifier = "exact" if value is not None else "missing"

            new_quantity = {
                "value": value,
                "unit": selected_quantity["unit"],
                "qualifier": qualifier,
                "source": selected_source,
                "vague_text": None
            }

            ingredient["quantity"] = new_quantity

            recipe.setdefault("user_overrides", []).append({
                "ingredient_id": ingredient["id"],
                "field": "quantity",
                "value": new_quantity,
                "at": now
            })

        uncertainty["state"] = "resolved"
        uncertainty["resolution"] = {
            "option_id": selected_option_id,
            "custom": selected_quantity if custom is not None else None,
            "resolved_at": now
        }

    else:
        raise ValueError("Invalid uncertainty action")

    # Recalculate recipe status based on remaining open uncertainties.
    has_open_uncertainties = any(
        item.get("state") == "open"
        for item in recipe.get("uncertainties", [])
    )

    if recipe.get("status") in ["needs_review", "ready"]:
        recipe["status"] = (
            "needs_review" if has_open_uncertainties else "ready"
        )

    recipe["updated_at"] = now

    await database.recipes.update_one(
        {
            "id": recipe_id,
            "device_id": device_id
        },
        {
            "$set": {
                "ingredients": recipe.get("ingredients", []),
                "uncertainties": recipe.get("uncertainties", []),
                "user_overrides": recipe.get("user_overrides", []),
                "status": recipe["status"],
                "updated_at": now
            }
        }
    )

    return recipe


async def delete_recipe(recipe_id: str, device_id: str):
    result = await database.recipes.delete_one({
        "id": recipe_id,
        "device_id": device_id
    })

    return result.deleted_count > 0


async def get_recipe_progress(recipe_id: str, device_id: str):
    recipe = await get_recipe(recipe_id, device_id)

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
    recipe = await get_recipe(recipe_id, device_id)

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
    recipe = await get_recipe(recipe_id, device_id)

    if recipe is None:
        return None

    base_servings = recipe["base_servings"]

    if base_servings <= 0:
        raise ValueError("Base servings must be greater than zero")

    factor = servings / base_servings
    scaled_ingredients = []

    for ingredient in recipe.get("ingredients", []):
        quantity = ingredient["quantity"].copy()

        value = quantity.get("value")
        qualifier = quantity.get("qualifier")
        unit = quantity.get("unit")

        display_hint = None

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

    return {
        "servings": servings,
        "base_servings": base_servings,
        "base_servings_assumed": recipe.get(
            "base_servings_assumed", False
        ),
        "ingredients": scaled_ingredients
    }
