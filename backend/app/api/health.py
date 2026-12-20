
from fastapi import APIRouter

from app.core.database import client

router = APIRouter()


@router.get("/health")
async def health_check():

    # Check MongoDB connection
    try:
        await client.admin.command("ping")
        mongo_status = True
    except Exception:
        mongo_status = False

    # S3 and Bedrock are not configured yet
    s3_status = None
    bedrock_status = None

    # Overall status depends on MongoDB
    status = "ok" if mongo_status else "degraded"

    return {
        "status": status,
        "mongo": mongo_status,
        "s3": s3_status,
        "bedrock": bedrock_status
    }
