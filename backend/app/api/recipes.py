from fastapi import BackgroundTasks
from app.services.orchestrator import process_job
import json
from pathlib import Path
from typing import Literal
from uuid import uuid4
from datetime import datetime, timezone

from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    UploadFile,
    File,
    Form
)
from pydantic import BaseModel, model_validator

from app.core.device import get_device_id
from app.core.database import database

from app.models.recipe import (
    Recipe,
    RecipeUpdate,
    RecipeProgress,
    ScaleRequest,
    ScaleResult,
    OptionValue
)

from app.models.enums import (
    RecipeKind,
    RecipeStatus,
    Language,
    JobStatus,
    JobStage
)

from app.services.recipe_service import (
    create_recipe,
    get_recipe,
    list_recipes,
    update_recipe,
    delete_recipe,
    get_recipe_progress,
    save_recipe_progress,
    scale_recipe,
    resolve_uncertainty
)

from app.services.storage_service import (
    upload_media_file,
    generate_media_url
)

router = APIRouter(
    prefix="/api/v1/recipes",
    tags=["Recipes"]
)


class UncertaintyUpdateRequest(BaseModel):
    action: Literal["resolve", "skip"]
    option_id: str | None = None
    custom: OptionValue | None = None

    @model_validator(mode="after")
    def validate_resolution(self):
        if self.action == "resolve":
            if (self.option_id is None) == (self.custom is None):
                raise ValueError(
                    "Provide exactly one of option_id or custom"
                )

        if self.action == "skip":
            if self.option_id is not None or self.custom is not None:
                raise ValueError(
                    "Skip action must not include option_id or custom"
                )

        return self


# POST create recipe and upload media
@router.post("", status_code=201)
async def create_recipe_endpoint(
    background_tasks: BackgroundTasks,
    audio: UploadFile = File(...),
    video: UploadFile | None = File(default=None),
    title: str = Form(default="Untitled recipe"),
    source_language: Language = Form(default=Language.en),
    display_language: Language = Form(default=Language.en),
    base_servings: int = Form(default=1, gt=0),
    device_id: str = Depends(get_device_id)
):
    if not audio.filename:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "AUDIO_REQUIRED",
                "message": "An audio file is required"
            }
        )

    recipe_id = str(uuid4())
    job_id = str(uuid4())

    try:
        audio_key = await upload_media_file(
            file=audio,
            device_id=device_id,
            recipe_id=recipe_id,
            media_type="audio"
        )

        video_key = None

        if video is not None:
            video_key = await upload_media_file(
                file=video,
                device_id=device_id,
                recipe_id=recipe_id,
                media_type="video"
            )

    except RuntimeError as error:
        raise HTTPException(
            status_code=503,
            detail={
                "code": "S3_UPLOAD_FAILED",
                "message": str(error)
            }
        )

    now = datetime.now(timezone.utc)

    recipe = Recipe(
        id=recipe_id,
        device_id=device_id,
        kind=RecipeKind.recorded,
        status=RecipeStatus.processing,
        title={"en": title},
        source_language=source_language,
        display_language=display_language,
        base_servings=base_servings,
        media={
            "audio_s3_key": audio_key,
            "video_s3_key": video_key
        },
        created_at=now,
        updated_at=now
    )

    await create_recipe(
        recipe.model_dump(mode="python")
    )

    job_document = {
        "id": job_id,
        "recipe_id": recipe_id,
        "device_id": device_id,
        "status": JobStatus.queued.value,
        "stage": JobStage.queued.value,
        "progress_pct": 0,
        "error": None,
        "created_at": now,
        "updated_at": now
    }

    await database.jobs.insert_one(job_document)
    background_tasks.add_task(process_job, job_id, recipe_id)

    return {
        "recipe_id": recipe_id,
        "job_id": job_id,
        "status": JobStatus.queued.value
    }


# GET demo recipe
@router.get("/demo", response_model=Recipe)
async def read_demo_recipe():
    demo_path = (
        Path(__file__).resolve().parent
        / "v1"
        / "demo_data"
        / "demo_recipe.json"
    )

    try:
        with demo_path.open("r", encoding="utf-8-sig") as file:
            recipe_data = json.load(file)

        return Recipe.model_validate(recipe_data)

    except FileNotFoundError:
        raise HTTPException(
            status_code=500,
            detail={
                "code": "DEMO_RECIPE_NOT_FOUND",
                "message": "Demo recipe file is missing"
            }
        )

    except (json.JSONDecodeError, ValueError):
        raise HTTPException(
            status_code=500,
            detail={
                "code": "INVALID_DEMO_RECIPE",
                "message": "Demo recipe data is invalid"
            }
        )


# PATCH resolve or skip an uncertainty
@router.patch(
    "/{recipe_id}/uncertainties/{uid}",
    response_model=Recipe
)
async def update_recipe_uncertainty(
    recipe_id: str,
    uid: str,
    request: UncertaintyUpdateRequest,
    device_id: str = Depends(get_device_id)
):
    try:
        recipe = await resolve_uncertainty(
            recipe_id=recipe_id,
            device_id=device_id,
            uncertainty_id=uid,
            action=request.action,
            option_id=request.option_id,
            custom=(
                request.custom.model_dump(mode="json")
                if request.custom is not None
                else None
            )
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
        message = str(error)

        if message in ["Uncertainty not found"]:
            status_code = 404
            code = "UNCERTAINTY_NOT_FOUND"
        else:
            status_code = 400
            code = "INVALID_UNCERTAINTY_ACTION"

        raise HTTPException(
            status_code=status_code,
            detail={
                "code": code,
                "message": message
            }
        )


# GET a recipe by ID
@router.get("/{recipe_id}", response_model=Recipe)
async def read_recipe(
    recipe_id: str,
    device_id: str = Depends(get_device_id)
):
    recipe = await get_recipe(recipe_id, device_id)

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
            "has_video": bool(
                recipe.get("media")
                and recipe["media"].get("video_s3_key")
            ),
            "open_uncertainties": sum(
                1 for uncertainty in recipe.get("uncertainties", [])
                if uncertainty.get("state") == "open"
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

# GET temporary URL for recipe media
@router.get("/{recipe_id}/media-url")
async def get_recipe_media_url(
    recipe_id: str,
    type: Literal["audio", "clean_audio", "video", "frame"],
    key: str | None = None,
    device_id: str = Depends(get_device_id)
):
    recipe = await get_recipe(recipe_id, device_id)

    if recipe is None:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "NOT_FOUND",
                "message": "Recipe not found"
            }
        )

    media = recipe.get("media")

    if not media:
        raise HTTPException(
            status_code=404,
            detail="Recipe media not found"
        )

    if type == "audio":
        s3_key = media.get("audio_s3_key")

    elif type == "clean_audio":
        s3_key = media.get("clean_audio_s3_key")

    elif type == "video":
        s3_key = media.get("video_s3_key")

    else:
        if not key:
            raise HTTPException(
                status_code=400,
                detail="Frame key is required"
            )

        frames = media.get("frames", [])

        matching_frame = next(
            (
                frame for frame in frames
                if frame.get("s3_key") == key
            ),
            None
        )

        s3_key = (
            matching_frame.get("s3_key")
            if matching_frame else None
        )

    if not s3_key:
        raise HTTPException(
            status_code=404,
            detail="Requested media not found"
        )

    try:
        url = await generate_media_url(s3_key)

    except RuntimeError:
        raise HTTPException(
            status_code=503,
            detail="Unable to generate media URL"
        )

    return {
        "recipe_id": recipe_id,
        "type": type,
        "url": url,
        "expires_in": 3600
    }

# DELETE a recipe
@router.delete("/{recipe_id}", status_code=204)
async def remove_recipe(
    recipe_id: str,
    device_id: str = Depends(get_device_id)
):
    deleted = await delete_recipe(recipe_id, device_id)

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
    progress = await get_recipe_progress(recipe_id, device_id)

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
        progress_data=progress.model_dump(mode="json")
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
    try:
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

    except ValueError as error:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "INVALID_SERVINGS",
                "message": str(error)
            }
        )
