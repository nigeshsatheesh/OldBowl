
from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException

from app.core.database import database
from app.core.device import get_device_id
from app.models.job import Job
from app.models.enums import JobStatus, JobStage
from app.services.orchestrator import process_job

router = APIRouter(
    prefix="/api/v1/jobs",
    tags=["Jobs"]
)


@router.get("/{job_id}", response_model=Job)
async def get_job(
    job_id: str,
    device_id: str = Depends(get_device_id)
):
    job = await database.jobs.find_one(
        {
            "id": job_id,
            "device_id": device_id
        },
        {"_id": 0}
    )

    if not job:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "JOB_NOT_FOUND",
                "message": "Job not found",
                "details": {}
            }
        )

    return Job.model_validate(job)


@router.post("/{job_id}/retry", response_model=Job)
async def retry_job(
    background_tasks: BackgroundTasks,
    job_id: str,
    device_id: str = Depends(get_device_id)
):
    job = await database.jobs.find_one(
        {
            "id": job_id,
            "device_id": device_id
        },
        {"_id": 0}
    )

    if not job:
        raise HTTPException(
            status_code=404,
            detail={
                "code": "JOB_NOT_FOUND",
                "message": "Job not found",
                "details": {}
            }
        )

    if job["status"] != JobStatus.failed.value:
        raise HTTPException(
            status_code=409,
            detail={
                "code": "JOB_NOT_RETRYABLE",
                "message": "Only failed jobs can be retried",
                "details": {}
            }
        )

    await database.jobs.update_one(
        {
            "id": job_id,
            "device_id": device_id,
            "status": JobStatus.failed.value
        },
        {
            "$set": {
                "status": JobStatus.queued.value,
                "stage": JobStage.queued.value,
                "progress_pct": 0,
                "error": None
            }
        }
    )

    updated_job = await database.jobs.find_one(
        {
            "id": job_id,
            "device_id": device_id
        },
        {"_id": 0}
    )

    if updated_job["status"] != JobStatus.queued.value:
        raise HTTPException(
            status_code=409,
            detail={
                "code": "JOB_RETRY_CONFLICT",
                "message": "Job could not be retried",
                "details": {}
            }
        )

    background_tasks.add_task(
        process_job,
        job_id,
        updated_job["recipe_id"]
    )

    return Job.model_validate(updated_job)
