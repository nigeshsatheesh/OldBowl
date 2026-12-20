
from contextlib import asynccontextmanager

from fastapi.testclient import TestClient

from app.main import app


@asynccontextmanager
async def no_database_lifespan(app):
    yield


def test_missing_device_id():
    original_lifespan = app.router.lifespan_context
    app.router.lifespan_context = no_database_lifespan

    try:
        with TestClient(app) as client:
            response = client.get("/api/v1/test-device")

        assert response.status_code == 400

        data = response.json()
        assert data["error"]["code"] == "DEVICE_ID_REQUIRED"
        assert data["error"]["message"] == "X-Device-Id header is required"

    finally:
        app.router.lifespan_context = original_lifespan
