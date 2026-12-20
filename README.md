# Old Bowl

> Preserve family recipes the way they are actually told — spoken in Hinglish or English, with sensory cues, honest uncertainties, smart scaling, and bilingual EN/HI output.

---

## Overview

Old Bowl turns recorded kitchen voice notes (and cooking videos) into structured, reviewable, bilingual recipes without inventing missing quantities. When a cook says *"thoda sa cheeni"* or *"ek mutthi kaju-badam"*, Old Bowl keeps it honestly vague and asks the user to confirm instead of guessing.

Key capabilities:
- **Audio & Video Media Pipeline** — FFmpeg + RNNoise denoising (with loudnorm fallback), audio extraction, stage-aligned frame sampling (`≤ 8` frames), and EN/HI WebVTT captions.
- **Core AI Recipe Agents (Strands + Amazon Bedrock)** — Extraction with sensory cues (`color deepens`, `raw smell gone`), uncertainty detection, Hindi Devanagari translation, and vision/chat support.
- **Deterministic Recipe Math** — Hindi/Hinglish lexicon, canonical unit conversion & bumping (`12 tsp → 4 tbsp`), friendly fraction formatting (`¼`, `⅓`, `½`, `¾`), and safe serving scaling that never multiplies vague/missing ingredients.

---

## Architecture

```mermaid
flowchart LR
  subgraph Client["Flutter App (Dart)"]
    UI["Screens S01–S10"]
  end
  subgraph Backend["FastAPI + Python 3.11+"]
    API["REST /api/v1 & Orchestrator"]
    MP["Media Pipeline\n(FFmpeg + RNNoise + WebVTT)"]
    LIB["Deterministic Libraries\n(lexicon · units · scaler)"]
    AI["Strands Agents\n(extract · detect · translate · vision)"]
  end
  S3[(Amazon S3)]
  TR[Amazon Transcribe]
  BR["Amazon Bedrock\n(Multimodal LLM)"]
  DB[(MongoDB Atlas)]

  UI --> API
  API --> DB
  API --> S3
  API --> MP --> S3
  API --> TR --> S3
  API --> AI --> BR
  API --> LIB
```

Processing flow:
`upload → S3 → denoise (FFmpeg + RNNoise) → [video: extract audio + frames] → Amazon Transcribe → ExtractionAgent → UncertaintyDetector → [VisionVerifier] → TranslatorAgent → WebVTT captions → MongoDB`

---

## Repository Structure

```text
OldBowl/
├─ backend/
│  ├─ app/
│  │  ├─ agents/          # Strands + Bedrock agents & prompts/
│  │  ├─ models/          # Pydantic v2 models mirroring backend-schema.md
│  │  ├─ media/           # denoise.py, video.py, frames.py, captions.py
│  │  └─ lib/             # lexicon.py, units.py, scaler.py
│  ├─ tests/              # pytest unit tests (MP libraries & media pipeline)
│  ├─ test_pipeline.py    # Live Bedrock runner -> fixtures/output_recipe.json
│  └─ .env                # Local env vars (git-ignored; never commit)
├─ fixtures/              # Golden-path transcript.json & output_recipe.json
├─ scripts/
│  └─ e2e_golden.py       # Golden-path E2E verification (--offline or live)
├─ project-documents/     # Authoritative specs (schema, tech req, plan, roles)
└─ README.md
```

---

## Setup Instructions

### Prerequisites
- Python **3.11+** (tested with Python 3.12)
- `pytest`
- **FFmpeg** ≥ 6 + `ffprobe` (for real audio/video processing; unit tests mock FFmpeg calls)
- Optional RNNoise model file placed at `backend/assets/rnnoise/model.rnnn` (if absent, `denoise.py` logs a warning and falls back to `loudnorm`-only normalization)
- AWS credentials with Amazon Bedrock access (for live AI pipeline runs)

### Install Python Dependencies

```bash
cd backend
python -m venv .venv
# Windows PowerShell: .venv\Scripts\Activate.ps1
# macOS/Linux: source .venv/bin/activate
pip install pydantic>=2 python-dotenv boto3 strands-agents pytest
```

### Environment Variables (`backend/.env`)

Create `backend/.env` locally (git-ignored). **Never commit secrets or real keys.**

```dotenv
# AWS & Bedrock
AWS_REGION=ap-south-1
AWS_ACCESS_KEY_ID=<your-access-key-id>
AWS_SECRET_ACCESS_KEY=<your-secret-access-key>
# AWS_SESSION_TOKEN=<optional-for-temporary-creds>
BEDROCK_REGION=us-east-1
BEDROCK_MODEL_ID=<enabled-multimodal-model-id>

# Storage & Transcribe
S3_BUCKET=oldbowl-media-dev
TRANSCRIBE_OUTPUT_PREFIX=transcripts/

# Database
MONGODB_URI=<your-mongodb-atlas-connection-string>
MONGODB_DB=oldbowl

# Media Pipeline & Limits
MAX_AUDIO_MB=25
MAX_AUDIO_MIN=10
FRAME_COUNT=8
DENOISE_ENABLED=true

# API
CORS_ORIGINS=*
```

> For deployed environments (EC2 / App Runner), prefer IAM instance/task roles over static access keys and restrict `CORS_ORIGINS` to your deployed app origins.

---

## Running Backend, Tests & Golden-Path E2E

Run commands from the `OldBowl/` repository root:

### 1. Run Unit Tests (`pytest`)

```bash
cd backend
pytest -v
```

### 2. Run Golden-Path E2E Verification (`T-26`)

Offline check (uses committed `fixtures/output_recipe.json`, no AWS call required):

```bash
python scripts/e2e_golden.py --offline
```

Live check (calls `run_recipe_agents()` against Amazon Bedrock):

```bash
python scripts/e2e_golden.py
```

### 3. Run the Live Agent Pipeline Runner (`T-25`)

```bash
python backend/test_pipeline.py
```

*(Reads `fixtures/transcript.json`, calls Bedrock, and saves `fixtures/output_recipe.json`.)*

---

## Team Role Ownership

| Role | Code | Owned Directories | Key Responsibilities |
|---|---|---|---|
| **Flutter Frontend & UX Lead** | **FE** | `app/` | Screens S01–S10, design tokens & components, EN/HI UI, Cook Mode |
| **Backend & Cloud Lead** | **BE** | `backend/app/{core,api,services,models}` | FastAPI endpoints, MongoDB Atlas, S3, Transcribe, job orchestrator, deployment |
| **AI Agents Lead** | **AI** | `backend/app/agents` | Extraction, sensory cues, uncertainty detection, Hindi translation, vision & chat agents |
| **Media Pipeline, QA & Demo Lead** | **MP** | `backend/app/{media,lib}`, `scripts/`, `fixtures/`, `backend/tests/`, `README.md` | FFmpeg/RNNoise denoise, video audio extraction, stage-aligned frame sampling, WebVTT captions, lexicon/units/scaler, E2E harness, QA & docs |

See `project-documents/` for the full specification set (`backend-schema.md`, `technical-requirement.md`, `implementation-plan.md`, `team-roles-and-milestones.md`).
