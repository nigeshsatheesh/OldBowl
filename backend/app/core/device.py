
from uuid import UUID

from fastapi import Header, HTTPException


async def get_device_id(
    x_device_id: UUID | None = Header(default=None, alias="X-Device-Id")
):
    if x_device_id is None:
        raise HTTPException(
            status_code=400,
            detail={
                "code": "DEVICE_ID_REQUIRED",
                "message": "X-Device-Id header is required",
                "details": {}
            }
        )

    return str(x_device_id)
