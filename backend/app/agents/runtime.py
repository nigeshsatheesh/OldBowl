"""Shared runtime helpers for Old Bowl Strands agents.

Implements the reliability rules in ``technical-requirement.md §7``:
1. Wrap each agent call with a timeout (default 45 s) and one retry.
2. On Pydantic ``ValidationError``, re-prompt once with the validation message.
3. If still failing/invalid, invoke the caller's safe fallback.
4. Log input/output size and latency with ``recipe_id`` / ``session_id`` / ``stage``
   (never logging full transcripts or secrets at INFO level).
"""

from __future__ import annotations

import json
import logging
import time
from concurrent.futures import ThreadPoolExecutor
from concurrent.futures import TimeoutError as FuturesTimeoutError
from pathlib import Path
from typing import Any, Callable, TypeVar

from pydantic import BaseModel, ValidationError

logger = logging.getLogger("oldbowl.agents")

PROMPTS_DIR = Path(__file__).resolve().parent / "prompts"

T = TypeVar("T", bound=BaseModel)


def load_prompt(filename: str) -> str:
    """Load a prompt markdown file from ``backend/app/agents/prompts/``."""
    path = PROMPTS_DIR / filename
    if not path.is_file():
        raise FileNotFoundError(f"Agent prompt file not found: {path}")
    return path.read_text(encoding="utf-8").strip()


def _estimate_size(value: Any) -> int:
    """Compute a lightweight character/byte size for observability logs."""
    if value is None:
        return 0
    if isinstance(value, (bytes, bytearray)):
        return len(value)
    if isinstance(value, str):
        return len(value)
    if isinstance(value, BaseModel):
        return len(value.model_dump_json())
    try:
        return len(json.dumps(value, default=str))
    except TypeError:
        return len(str(value))


def _call_with_timeout(fn: Callable[[], T], timeout_s: float) -> T:
    """Run ``fn`` in a worker thread with a wall-clock timeout."""
    executor = ThreadPoolExecutor(max_workers=1)
    future = executor.submit(fn)
    try:
        return future.result(timeout=timeout_s)
    except FuturesTimeoutError as exc:
        future.cancel()
        raise TimeoutError(f"Agent call exceeded {timeout_s:.1f}s timeout") from exc
    finally:
        executor.shutdown(wait=False, cancel_futures=True)


def run_structured_with_reliability(
    *,
    stage: str,
    input_summary_obj: Any,
    invoke_once: Callable[[str | None], T],
    output_model: type[T],
    fallback_factory: Callable[[Exception], T],
    timeout_s: float = 45.0,
    max_retries: int = 1,
    recipe_id: str | None = None,
    session_id: str | None = None,
) -> tuple[T, bool]:
    """Execute a structured-output agent call with timeout, retry, and fallback.

    Args:
        stage: Short logical stage name (e.g. ``cooking_chat``, ``dish_photo``).
        input_summary_obj: Object measured for ``input_size`` logging only.
        invoke_once: Callable accepting an optional validation-error hint string
            (populated only when re-prompting after a ``ValidationError``).
        output_model: Expected Pydantic v2 model class for validation.
        fallback_factory: Returns a safe ``output_model`` instance if retries fail.
        timeout_s: Timeout in seconds per attempt.
        max_retries: Number of retries for transient errors (default 1).
        recipe_id: Optional recipe identifier for structured logging.
        session_id: Optional chat session identifier for structured logging.

    Returns:
        Tuple of ``(validated_result, used_fallback)``.
    """
    started = time.perf_counter()
    input_size = _estimate_size(input_summary_obj)
    validation_hint: str | None = None
    validation_reprompted = False
    attempts = 0
    max_non_validation_attempts = 1 + max(0, max_retries)
    last_error: Exception | None = None

    while True:
        attempts += 1
        try:
            raw = _call_with_timeout(
                lambda hint=validation_hint: invoke_once(hint),
                timeout_s=timeout_s,
            )
            if isinstance(raw, output_model):
                validated = raw
            elif isinstance(raw, BaseModel):
                validated = output_model.model_validate(raw.model_dump(by_alias=True))
            else:
                validated = output_model.model_validate(raw)

            duration_ms = int((time.perf_counter() - started) * 1000)
            logger.info(
                "agent_call_succeeded",
                extra={
                    "recipe_id": recipe_id,
                    "session_id": session_id,
                    "stage": stage,
                    "duration_ms": duration_ms,
                    "attempts": attempts,
                    "input_size": input_size,
                    "output_size": _estimate_size(validated),
                },
            )
            return validated, False

        except ValidationError as exc:
            last_error = exc
            if not validation_reprompted:
                validation_reprompted = True
                validation_hint = (
                    "Your previous output failed schema validation. "
                    "Fix these errors and return a valid response:\n"
                    f"{exc}"
                )
                logger.warning(
                    "agent_validation_reprompt",
                    extra={
                        "recipe_id": recipe_id,
                        "session_id": session_id,
                        "stage": stage,
                        "attempts": attempts,
                    },
                )
                continue
            break

        except Exception as exc:  # noqa: BLE001 — agent reliability boundary
            last_error = exc
            if attempts < max_non_validation_attempts:
                logger.warning(
                    "agent_call_retry",
                    extra={
                        "recipe_id": recipe_id,
                        "session_id": session_id,
                        "stage": stage,
                        "attempts": attempts,
                        "error_type": type(exc).__name__,
                    },
                )
                continue
            break

    duration_ms = int((time.perf_counter() - started) * 1000)
    fallback = fallback_factory(last_error or RuntimeError("Unknown agent failure"))
    logger.error(
        "agent_call_fallback",
        extra={
            "recipe_id": recipe_id,
            "session_id": session_id,
            "stage": stage,
            "duration_ms": duration_ms,
            "attempts": attempts,
            "input_size": input_size,
            "output_size": _estimate_size(fallback),
            "error_type": type(last_error).__name__ if last_error else "Unknown",
        },
    )
    return fallback, True
