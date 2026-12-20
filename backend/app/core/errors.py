
from fastapi import Request
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
from starlette.responses import JSONResponse


class AppError(Exception):
    def __init__(
        self,
        code: str,
        message: str,
        status_code: int = 400,
        details: dict | None = None
    ):
        self.code = code
        self.message = message
        self.status_code = status_code
        self.details = details or {}


def error_response(code, message, details=None, status_code=500):
    return JSONResponse(
        status_code=status_code,
        content={
            "error": {
                "code": code,
                "message": message,
                "details": details or {}
            }
        }
    )


async def app_error_handler(request: Request, exc: AppError):
    return error_response(
        exc.code,
        exc.message,
        exc.details,
        exc.status_code
    )


async def validation_error_handler(
    request: Request,
    exc: RequestValidationError
):
    return error_response(
        "VALIDATION_ERROR",
        "The request contains invalid data.",
        {"errors": exc.errors()},
        422
    )


async def http_error_handler(
    request: Request,
    exc: StarletteHTTPException
):
    detail = exc.detail

    if isinstance(detail, dict):
        return error_response(
            detail.get("code", "INTERNAL"),
            detail.get("message", "Request failed."),
            detail.get("details", {}),
            exc.status_code
        )

    code = "NOT_FOUND" if exc.status_code == 404 else "INTERNAL"

    return error_response(
        code,
        str(detail),
        {},
        exc.status_code
    )


async def unexpected_error_handler(request: Request, exc: Exception):
    return error_response(
        "INTERNAL",
        "An unexpected server error occurred.",
        {},
        500
    )
