import boto3
from pathlib import Path
from uuid import uuid4

from botocore.config import Config
from botocore.exceptions import BotoCoreError, ClientError
from starlette.concurrency import run_in_threadpool

from app.core.config import settings


def get_s3_client():
    return boto3.client(
        "s3",
        region_name=settings.AWS_REGION,
        config=Config(signature_version="s3v4")
    )


def _upload_file(file_object, key: str, content_type: str):
    if not settings.S3_BUCKET:
        raise RuntimeError("S3_BUCKET is not configured")

    s3 = get_s3_client()

    s3.upload_fileobj(
        file_object,
        settings.S3_BUCKET,
        key,
        ExtraArgs={"ContentType": content_type}
    )

    return key


async def upload_media_file(
    file,
    device_id: str,
    recipe_id: str,
    media_type: str
):
    if not settings.S3_BUCKET:
        raise RuntimeError("S3 bucket is not configured")

    extension = Path(file.filename or "").suffix.lower()

    filename = f"{uuid4().hex}{extension}"

    key = (
        f"devices/{device_id}/"
        f"recipes/{recipe_id}/"
        f"{media_type}/{filename}"
    )

    try:
        return await run_in_threadpool(
            _upload_file,
            file.file,
            key,
            file.content_type or "application/octet-stream"
        )

    except (ClientError, BotoCoreError) as error:
        raise RuntimeError("S3 upload failed") from error


def _generate_presigned_url(key: str, expires_in: int):
    if not settings.S3_BUCKET:
        raise RuntimeError("S3_BUCKET is not configured")

    s3 = get_s3_client()

    return s3.generate_presigned_url(
        ClientMethod="get_object",
        Params={
            "Bucket": settings.S3_BUCKET,
            "Key": key
        },
        ExpiresIn=expires_in
    )


async def generate_media_url(
    key: str,
    expires_in: int = 3600
):
    try:
        return await run_in_threadpool(
            _generate_presigned_url,
            key,
            expires_in
        )

    except (ClientError, BotoCoreError) as error:
        raise RuntimeError("Could not generate media URL") from error


def _delete_media_file(key: str):
    if not settings.S3_BUCKET:
        raise RuntimeError("S3_BUCKET is not configured")

    s3 = get_s3_client()

    s3.delete_object(
        Bucket=settings.S3_BUCKET,
        Key=key
    )


async def delete_media_file(key: str):
    try:
        await run_in_threadpool(
            _delete_media_file,
            key
        )

    except (ClientError, BotoCoreError) as error:
        raise RuntimeError("S3 media deletion failed") from error
