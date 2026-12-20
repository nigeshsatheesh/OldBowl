import asyncio
import json
import logging
import time
import uuid

import boto3

logger = logging.getLogger(__name__)

POLL_SECONDS = 2
TIMEOUT_SECONDS = 180


class TranscribeError(Exception):
    def __init__(self, code: str, message: str):
        self.code = code
        self.message = message
        super().__init__(message)


def parse_transcribe_json(data: dict) -> list[dict]:
    items = data.get("results", {}).get("items", [])
    segments = []
    words = []
    start = None
    end = None
    confidence_values = []

    for item in items:
        item_type = item.get("type")
        alternatives = item.get("alternatives", [])
        if not alternatives:
            continue

        content = alternatives[0].get("content", "")

        if item_type == "punctuation":
            if words:
                words[-1] += content
                if content in {".", "?", "!"}:
                    segments.append({
                        "start_s": start,
                        "end_s": end,
                        "text": " ".join(words),
                        "confidence": (
                            sum(confidence_values) / len(confidence_values)
                            if confidence_values else None
                        ),
                    })
                    words = []
                    start = end = None
                    confidence_values = []
            continue

        if item_type != "pronunciation":
            continue

        word_start = float(item.get("start_time", 0))
        word_end = float(item.get("end_time", word_start))

        if start is None:
            start = word_start

        if end is not None and word_start - end > 0.7 and words:
            segments.append({
                "start_s": start,
                "end_s": end,
                "text": " ".join(words),
                "confidence": (
                    sum(confidence_values) / len(confidence_values)
                    if confidence_values else None
                ),
            })
            words = []
            confidence_values = []
            start = word_start

        words.append(content)
        end = word_end

        confidence = alternatives[0].get("confidence")
        if confidence is not None:
            confidence_values.append(float(confidence))

    if words:
        segments.append({
            "start_s": start,
            "end_s": end,
            "text": " ".join(words),
            "confidence": (
                sum(confidence_values) / len(confidence_values)
                if confidence_values else None
            ),
        })

    return segments


def _transcribe_blocking(bucket, key, language, region, output_prefix):
    client = boto3.client("transcribe", region_name=region)
    s3 = boto3.client("s3", region_name=region)

    job_name = f"oldbowl-{uuid.uuid4().hex}"

    params = {
        "TranscriptionJobName": job_name,
        "Media": {"MediaFileUri": f"s3://{bucket}/{key}"},
        "MediaFormat": key.rsplit(".", 1)[-1].lower(),
        "OutputBucketName": bucket,
        "OutputKey": f"{output_prefix.rstrip('/')}/{job_name}.json",
    }

    if language in ("en", "en-IN"):
        params["LanguageCode"] = "en-IN"
    elif language in ("hi", "hi-IN"):
        params["LanguageCode"] = "hi-IN"
    else:
        params["IdentifyLanguage"] = True
        params["LanguageOptions"] = ["en-IN", "hi-IN"]

    client.start_transcription_job(**params)

    deadline = time.time() + TIMEOUT_SECONDS

    while time.time() < deadline:
        response = client.get_transcription_job(
            TranscriptionJobName=job_name
        )
        job = response["TranscriptionJob"]
        status = job["TranscriptionJobStatus"]

        if status == "COMPLETED":
            output_key = job.get(
                "Transcript",
                {},
            ).get("TranscriptFileUri")

            if not output_key:
                raise TranscribeError(
                    "TRANSCRIPT_MISSING",
                    "Transcription completed without an output file.",
                )

            # The output key is known from the job configuration.
            result = s3.get_object(
                Bucket=bucket,
                Key=params["OutputKey"],
            )
            data = json.loads(result["Body"].read().decode("utf-8"))
            return parse_transcribe_json(data)

        if status == "FAILED":
            reason = job.get("FailureReason", "Unknown AWS error")
            raise TranscribeError("TRANSCRIBE_FAILED", reason)

        time.sleep(POLL_SECONDS)

    raise TranscribeError(
        "TRANSCRIBE_TIMEOUT",
        "Transcription timed out.",
    )


async def transcribe_audio(
    bucket: str,
    key: str,
    language: str | None = None,
    region: str = "ap-south-1",
    output_prefix: str = "transcriptions",
) -> list[dict]:
    segments = await asyncio.to_thread(
        _transcribe_blocking,
        bucket,
        key,
        language,
        region,
        output_prefix,
    )

    if not segments:
        raise TranscribeError(
            "EMPTY_TRANSCRIPT",
            "No speech was detected in the audio.",
        )

    return segments