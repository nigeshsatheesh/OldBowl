from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
from app.api.translation import router as translation_router
from app.core.errors import (
    AppError,
    app_error_handler,
    validation_error_handler,
    http_error_handler,
    unexpected_error_handler
)
from app.api.health import router as health_router
from contextlib import asynccontextmanager

from fastapi import FastAPI, Depends

from app.core.database import client, database
from app.core.device import get_device_id
from app.api.recipes import router as recipes_router
from app.api.jobs import router as jobs_router
from app.models.user import UserUpdate
from app.services.user_service import (
    get_or_create_user,
    update_user
)


@asynccontextmanager
async def lifespan(app: FastAPI):
    await client.admin.command("ping")
    print(f"Connected to MongoDB database: {database.name}")

    yield

    await client.close()
    print("MongoDB connection closed")


app = FastAPI(
    title="Old Bowl API",
    lifespan=lifespan,
    dependencies=[Depends(get_device_id)]
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.add_exception_handler(AppError, app_error_handler)

app.add_exception_handler(
    RequestValidationError,
    validation_error_handler
)

app.add_exception_handler(
    StarletteHTTPException,
    http_error_handler
)

app.add_exception_handler(
    Exception,
    unexpected_error_handler
)

app.include_router(recipes_router)
app.include_router(jobs_router)
app.include_router(translation_router)

app.include_router(health_router, prefix="/api/v1")
@app.get("/api/v1/test-device")
async def test_device(
    device_id: str = Depends(get_device_id)
):
    return {
        "message": "Device ID received successfully",
        "device_id": device_id
    }


@app.get("/api/v1/users/me")
async def get_current_user(
    device_id: str = Depends(get_device_id)
):
    user = await get_or_create_user(device_id)

    return user.model_dump(
        by_alias=True,
        mode="json"
    )


@app.put("/api/v1/users/me")
async def update_current_user(
    user_update: UserUpdate,
    device_id: str = Depends(get_device_id)
):
    user = await update_user(device_id, user_update)

    return user.model_dump(
        by_alias=True,
        mode="json"
    )
