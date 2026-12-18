# Old Bowl — Technical Requirement

> **Doc set v1.2 · 18 Dec 2026 · Doc 2 of 7**
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> FR/NFR IDs refer to `project-requirement.md`. Field names and endpoints refer to `backend-schema.md`.

---

## 1. Architecture

```mermaid
flowchart LR
  subgraph Client["Flutter app (Dart)"]
    UI[Screens S01–S10]
  end
  subgraph API["FastAPI (Python 3.11)"]
    R[REST /api/v1]
    O[Job orchestrator]
    M[Media pipeline\nFFmpeg + RNNoise]
    A[Strands agents]
  end
  S3[(Amazon S3)]
  TR[Amazon Transcribe]
  BR[Amazon Bedrock\nmultimodal LLM]
  DB[(MongoDB Atlas)]

  UI -- HTTPS JSON / multipart --> R
  R --> DB
  R -- presigned URLs --> S3
  R --> O
  O --> M --> S3
  O --> TR --> S3
  O --> A --> BR
  A --> DB
  UI -- presigned GET --> S3
```

**Processing flow (matches the 9-step workflow in the brief):**
`upload → S3 → denoise (FFmpeg+RNNoise) → [video: extract audio + frames] → Transcribe → ExtractionAgent → UncertaintyDetector → [VisionVerifier] → Translator → save to MongoDB → status needs_review|ready`.

## 2. Technology stack

| Layer | Choice | Notes |
|---|---|---|
| Mobile/web client | **Flutter (Dart)**, stable channel | State: `riverpod`; routing: `go_router`; HTTP: `dio`; audio record: `record`; playback: `just_audio`; video: `video_player`; picking: `file_picker`, `image_picker`; i18n: `flutter_localizations` + ARB (`en`, `hi`); fonts via `google_fonts`; animation: `lottie` / `flutter_animate`. |
| API | **FastAPI** (Python 3.11), `uvicorn`, `pydantic` v2 | Async; OpenAPI at `/openapi.json` is the contract source for the Dart client. |
| DB | **MongoDB Atlas** via `motor` (async) | Free-tier M0; see `backend-schema.md`. |
| Object storage | **Amazon S3** via `boto3` | One private bucket; presigned PUT/GET. |
| STT | **Amazon Transcribe** (batch job from S3) | Language codes `en-IN`, `hi-IN`; word/segment timestamps. |
| LLM | **Amazon Bedrock** multimodal model (Claude-class) | Model ID from env `BEDROCK_MODEL_ID`; one text+vision model for all agents (verify access Day 1). |
| Agents | **Strands Agents SDK** (`strands-agents`) | `Agent`, `@tool`, `BedrockModel`, `agent.structured_output(PydanticModel, prompt)`. |
| Audio/video | **FFmpeg** (≥ 6) + **RNNoise** via the `arnndn` filter | RNNoise model file `.rnnn` bundled in repo. |
| Tests | `pytest`, `httpx`, Flutter `flutter_test` | Golden-path fixtures in `/fixtures`. |
| Packaging/deploy | Docker; EC2 (t3.small) or AWS App Runner; fallback: local + tunnel (ngrok/cloudflared) | Decided in T-41; the app reads base URL from `--dart-define=API_BASE_URL`. |

## 3. Repository layout (monorepo)

```
old-bowl/
├─ docs/                      # the 7 .md documents (this set)
├─ backend/
│  ├─ app/
│  │  ├─ main.py              # FastAPI app, router include, CORS
│  │  ├─ core/                # config.py (env), logging.py, errors.py, deps.py (device id)
│  │  ├─ api/v1/              # recipes.py, jobs.py, chat.py, preferences.py, media.py, health.py
│  │  ├─ models/              # pydantic models (mirror backend-schema.md)
│  │  ├─ services/            # s3.py, transcribe.py, mongo.py, orchestrator.py
│  │  ├─ media/               # denoise.py, video.py, frames.py, captions.py
│  │  ├─ agents/              # extraction.py, uncertainty.py, vision.py, translator.py,
│  │  │                       # chat.py (+tools), taste.py, substitutions.py, combiner.py, prompts/
│  │  └─ lib/                 # units.py, scaler.py, lexicon.py (Hindi numbers, vague phrases)
│  ├─ tests/
│  ├─ assets/rnnoise/model.rnnn
│  ├─ Dockerfile  ·  requirements.txt  ·  .env.example
├─ app/                       # Flutter project
│  ├─ lib/{core,theme,l10n,data,features/<feature>,widgets}/
│  └─ assets/{lottie,images,fonts}/
├─ fixtures/                  # golden-path audio/video, transcript.json, expected_recipe.json
└─ README.md
```

## 4. Configuration (environment variables)

| Variable | Example / meaning |
|---|---|
| `AWS_REGION` | `ap-south-1` (confirm Bedrock model availability; otherwise use the region where the model is enabled for `BEDROCK_REGION`) |
| `BEDROCK_REGION`, `BEDROCK_MODEL_ID` | Region and model ID of the enabled multimodal model |
| `S3_BUCKET` | `oldbowl-media-dev` |
| `TRANSCRIBE_OUTPUT_PREFIX` | `transcripts/` |
| `MONGODB_URI`, `MONGODB_DB` | Atlas connection string; DB `oldbowl` |
| `MAX_AUDIO_MB`, `MAX_AUDIO_MIN` | `25`, `10` |
| `FRAME_COUNT` | `8` (max frames sent to the vision model) |
| `DENOISE_ENABLED` | `true` |
| `CORS_ORIGINS` | `*` in local dev only; restrict to the deployed app/web origins at deploy time (T-41) |
| Flutter: `API_BASE_URL` | via `--dart-define` |

Secrets live only in `backend/.env` (git-ignored) or the host's environment. AWS credentials come from the instance role or the developer's AWS profile — **never in the Flutter app**.

## 5. Media pipeline (owner: MP; orchestrated by BE)

> **Milestone note:** M1 processes **audio only**. Video handling (items 2–3 below: video upload, audio extraction from video, frame sampling) is wired into the pipeline in M2 (T-33, T-34).

1. **Normalise + denoise** (`media/denoise.py`)
   ```bash
   ffmpeg -y -i in.m4a -ac 1 -ar 16000 \
     -af "highpass=f=80,arnndn=m=assets/rnnoise/model.rnnn,loudnorm=I=-16:TP=-1.5:LRA=11" \
     clean.wav
   ```
   Output `clean/audio.wav`. If `DENOISE_ENABLED=false` or the filter fails, fall back to normalise-only and log a warning (do not fail the job).
2. **Video → audio** (`media/video.py`): `ffmpeg -i video.mp4 -vn -ac 1 -ar 16000 raw_audio.wav`, then step 1.
3. **Frame sampling** (`media/frames.py`)
   - M1/M2 baseline: uniform sampling of `FRAME_COUNT` frames across the duration.
   - **Stage-aligned sampling (T-34):** after extraction, pick the frame at each step's `start_s + 0.5·(end_s−start_s)` and at each timestamp where an ingredient with a quantity is spoken (`ingredient.timestamp_s`). Cap at `FRAME_COUNT`; `ffmpeg -ss <t> -i video.mp4 -frames:v 1 -vf scale=768:-1 frame_<t>.jpg`.
4. **Captions** (`media/captions.py`): transcript segments → WebVTT per language, saved to `captions/{lang}.vtt`.

## 6. Speech recognition

- Start batch job with `LanguageCode` from the user's choice (`en-IN` or `hi-IN`); if the user did not choose, use `IdentifyLanguage` with `LanguageOptions=["en-IN","hi-IN"]`. **Spike in T-09** to confirm which gives better Hinglish results and lock the choice in `config.py`.
- Output JSON stored in S3; parser (`services/transcribe.py`) converts to `transcript.segments[]` by grouping items into sentence-like segments (pause > 0.7 s or punctuation) with `start_s`, `end_s`, `text`, `confidence` (mean of item confidences).
- Poll job status every 2 s with a 3-minute timeout → job `failed` with message `TRANSCRIBE_TIMEOUT`.

## 7. Agent design (Strands + Bedrock) — owner: AI

All agents share one `BedrockModel(model_id=BEDROCK_MODEL_ID, region_name=BEDROCK_REGION, temperature≤0.3)`. All structured outputs are **Pydantic models** identical to `backend-schema.md` (`models/`). Prompts live in `agents/prompts/*.md`.

| Agent | Input | Output | Rules |
|---|---|---|---|
| **ExtractionAgent** | transcript segments | `ExtractedRecipe` (title, base_servings?, ingredients[], steps[]) | Quote `raw_phrase` verbatim; every ingredient/step gets the segment `timestamp_s`; capture **cues** into `step.cue` + `cue_type`; **never invent** quantities — use `qualifier: "vague" \| "missing"`. Canonical text in English; keep Hindi ingredient words in `raw_phrase`. |
| **UncertaintyDetector** | `ExtractedRecipe` + transcript | `uncertainties[]` | Flags: `missing_quantity`, `vague_quantity`, `unclear_step`, `inconsistency` (e.g. two different amounts for one ingredient), with a **question** and 2–4 **options** (e.g. pinch / ½ tsp / 1 tsp for "thoda sa"). Uses `lib/lexicon.py` for vague phrases (thoda sa, ek mutthi, andaaze se, zara…). |
| **VisionVerifierAgent** (M2) | stage-aligned frames + recipe | per-frame `observed_ingredients`, `stage`, and **mismatch** uncertainties | Compares visual amount estimates with spoken ones; only flags when difference is material (> 25 % or a different ingredient); wording must be "appears to be" (visual estimates are approximate). |
| **TranslatorAgent** | LocalizedText fields | `hi` for each field (and for captions) | Hindi in Devanagari; keep ingredient names natural (e.g. "gajar", "ghee"); units translated (चम्मच, कप). |
| **CookingChatAgent** (M2) | recipe, history, user message, optional photo | `ChatReply` | Tools below; answers in the user's language; cites step numbers; never contradicts recipe data without saying it is a suggestion. |
| **TasteAgent / SubstitutionAgent** (M2) | recipe + preferences / ingredient | `CustomiseResult` / `SubstitutionResult` | Return concrete quantities, reasons, and impact. May be exposed as tools of the chat agent **and** as dedicated endpoints. |
| **CombinerAgent** (M2, optional) | two recipes + preferences | new `Recipe` | Explains merge decisions in the recipe's localized `summary` field (`Recipe.summary`). |

**Chat agent tools (`@tool`):** `get_recipe()`, `scale_recipe(servings)`, `suggest_substitution(ingredient_id)`, `apply_taste_preferences(text)`, `check_dish_photo(step_id)` (vision), `get_step(step_id)`.

**Reliability rules:** (1) each agent call wrapped with timeout (45 s) and one retry; (2) on validation error, re-prompt with the validation message once; (3) if still invalid, return a safe fallback (empty list + `inconsistency` uncertainty "Couldn't read this part clearly"); (4) log every agent input/output size and latency.

## 8. Deterministic libraries (owner: MP) — no LLM

- `lib/units.py`: canonical unit enum, conversion (tsp↔tbsp↔ml, cup↔ml, g↔kg), Hindi/English unit aliases (chammach→tbsp, katori→cup-ish flagged approx).
- `lib/scaler.py`: `scale(recipe, servings) -> ingredients[]`: multiplies `exact`/`approx` quantities by `servings / base_servings`; **vague/missing are not scaled** and get `display_hint: "adjust_to_taste"`; rounds to friendly fractions (¼, ⅓, ½, ¾) and bumps units when sensible (e.g. 12 tsp → 4 tbsp).
- `lib/lexicon.py`: Hindi number words (ek, do, teen, aadha, dedh, dhai…) and vague-phrase list shared with the AI prompts.

## 9. API and contract rules

- Base path `/api/v1` (all endpoint paths in `backend-schema.md` and `app-flow.md` are relative to it); JSON (snake_case); multipart for uploads; timestamps ISO-8601 UTC; durations in seconds as float.
- Every request carries `X-Device-Id` (UUID generated on first app launch); server scopes all data by it.
- Long work is **asynchronous**: `POST /recipes` returns `{recipe_id, job_id}`; client polls `GET /jobs/{job_id}` every 2 s.
- Errors use the envelope in `backend-schema.md §6`.
- The Flutter data layer is generated/validated from `/openapi.json` (T-18).

## 10. Non-functional implementation notes

| NFR | How |
|---|---|
| NFR-01 | Run independent steps concurrently: translation and caption generation in parallel after extraction; cap frames at 8; use `temperature ≤ 0.3` and short prompts. |
| NFR-02 | Job `stage` + `progress_pct` updated at each step (see stage enum in schema). |
| NFR-03 | `structured_output` + Pydantic validation; unit tests on fixtures. |
| NFR-04 | Presigned URLs expire in 15 min; bucket private; CORS only for presigned PUT if web client used. |
| NFR-05 | Fonts with Devanagari support (see `uiux-brief.md`); ARB files for all UI strings. |
| NFR-06 | Orchestrator wraps each stage in try/except → `jobs.error {code, message}`; recipe `status: "failed"`; retry endpoint `POST /jobs/{id}/retry`. |

## 11. Security and privacy

Anonymous device scoping; no PII stored; media private in S3; presigned URLs only; user may delete a recipe (`DELETE /recipes/{id}` removes DB record and S3 prefix). Logs must not contain full transcripts at INFO level.

## 12. Observability and testing

- Structured JSON logs with `recipe_id`, `job_id`, `stage`, `duration_ms`.
- `GET /health` returns `{status, mongo, s3, bedrock}`: `mongo`/`s3` are booleans and `bedrock` is a cached boolean (`null` if not yet checked) — identical to `backend-schema §5.3`.
- **Test layers:** unit (scaler, units, lexicon, transcribe parser); agent tests against `fixtures/transcript.json` asserting against `fixtures/expected_recipe.json` (loose match on key fields); E2E script `scripts/e2e_golden.py` (T-26) running the full pipeline; Flutter widget tests for checklist and scaler display.

## 13. Day-1 technical spikes (must finish before building on them)

| Spike | Owner | Exit criteria |
|---|---|---|
| Bedrock model access + Strands `structured_output` works | AI (T-11) | Returns a validated Pydantic object. |
| Transcribe on Hinglish sample (en-IN vs hi-IN vs identify) | MP + BE (T-09, T-04) | Chosen setting recorded in `config.py`. |
| RNNoise via FFmpeg `arnndn` on sample | MP (T-07) | Clean WAV produced; transcript quality not worse than raw. |
| S3 presigned PUT from Flutter | BE + FE (T-03, T-17) | A file uploads from the app. |
| Flutter ↔ API on a real device/emulator | FE + BE (T-06) | Mock recipe renders in the app. |
