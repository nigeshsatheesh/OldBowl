import asyncio
import logging
import os
import tempfile
import uuid
from datetime import datetime, timezone
from pathlib import Path

import boto3

from app.core.database import database
from app.services.transcribe_service import transcribe_audio, TranscribeError
from app.agents.pipeline import run_recipe_agents
from app.models.recipe import Transcript, TranscriptSegment

logger = logging.getLogger(__name__)


def now():
    return datetime.now(timezone.utc)


async def update_job(job_id, **fields):
    fields["updated_at"] = now()
    await database.jobs.update_one(
        {"id": job_id},
        {"$set": fields},
    )


async def process_job(job_id: str, recipe_id: str):
    recipe = await database.recipes.find_one({"id": recipe_id})

    if not recipe:
        await update_job(
            job_id,
            status="failed",
            error={"code": "RECIPE_NOT_FOUND", "message": "Recipe not found"},
        )
        return

    try:
        await update_job(
            job_id,
            status="running",
            stage="uploaded",
            progress_pct=10,
            error=None,
        )

        media = recipe.get("media") or {}
        audio_key = media.get("audio_s3_key")

        if not audio_key:
            raise TranscribeError(
                "AUDIO_MISSING",
                "Recipe does not contain an audio S3 key.",
            )

        bucket = os.getenv("S3_BUCKET")
        region = os.getenv("AWS_REGION", "ap-south-1")

        if not bucket:
            raise TranscribeError(
                "S3_BUCKET_MISSING",
                "S3_BUCKET is not configured.",
            )

        await update_job(
            job_id,
            stage="transcribing",
            progress_pct=25,
        )

        raw_segments = await transcribe_audio(
            bucket=bucket,
            key=audio_key,
            language=recipe.get("source_language", "en"),
            region=region,
        )

        transcript_text = " ".join(
            segment["text"] for segment in raw_segments
        )

        language = recipe.get("source_language", "en")
        transcript = Transcript(
            language_code=language,
            text=transcript_text,
            segments=[
                TranscriptSegment(
                    id=str(uuid.uuid4()),
                    start_s=segment["start_s"],
                    end_s=segment["end_s"],
                    text=segment["text"],
                    confidence=segment.get("confidence"),
                )
                for segment in raw_segments
            ],
        )

        await database.recipes.update_one(
            {"id": recipe_id},
            {
                "$set": {
                    "transcript": transcript.model_dump(mode="python"),
                    "updated_at": now(),
                }
            },
        )

        await update_job(
            job_id,
            stage="extracting",
            progress_pct=60,
        )

        generated = await asyncio.to_thread(
            run_recipe_agents,
            transcript,
            device_id=recipe["device_id"],
            source_language=language,
            display_language=recipe.get("display_language", "en"),
        )

        generated_data = generated.model_dump(mode="python")

        fields_to_merge = [
            "title",
            "summary",
            "source_language",
            "display_language",
            "base_servings",
            "base_servings_assumed",
            "transcript",
            "ingredients",
            "steps",
            "uncertainties",
            "user_overrides",
            "status",
        ]

        updates = {
            field: generated_data[field]
            for field in fields_to_merge
            if field in generated_data
        }
        updates["updated_at"] = now()

        await database.recipes.update_one(
            {"id": recipe_id},
            {"$set": updates},
        )

        await update_job(
            job_id,
            status="succeeded",
            stage="done",
            progress_pct=100,
            error=None,
        )

        logger.info("Recipe processing completed: %s", recipe_id)

    except Exception as exc:
        logger.exception("Recipe processing failed: %s", recipe_id)

        await database.jobs.update_one(
            {"id": job_id},
            {
                "$set": {
                    "status": "failed",
                    "error": {
                        "code": getattr(exc, "code", "PROCESSING_FAILED"),
                        "message": str(exc),
                    },
                    "updated_at": now(),
                }
            },
        )

        await database.recipes.update_one(
            {"id": recipe_id},
            {
                "$set": {
                    "status": "failed",
                    "updated_at": now(),
                }
            },
        )