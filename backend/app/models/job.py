
from pydantic import BaseModel, Field

from .enums import JobStatus, JobStage


class JobError(BaseModel):
    code: str
    message: str


class Job(BaseModel):
    id: str
    recipe_id: str
    status: JobStatus
    stage: JobStage
    progress_pct: int = Field(ge=0, le=100)
    error: JobError | None = None
