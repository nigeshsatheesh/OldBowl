  # Old Bowl — Core AI Recipe Agents Work Summary

**Project:** Old Bowl (Winter Hacks)  
**Branch:** `feat/T-11-T-25-recipe-agents`  
**Commit:** `d6a677d714ad4f8c9ae0f53bf4eb1b5e88b985f1` (`T-11 to T-25: implement and verify Core AI recipe agents pipeline`)  
**Scope:** AI Agent tasks **T-11, T-12, T-13, T-14, T-24, and T-25** (FE/BE/MP tasks T-15–T-23 are outside this branch)  
**Remote status:** Pushed and matched at `origin/feat/T-11-T-25-recipe-agents`  
**Generated:** 2026-12-20

---

## 1. Core AI Recipe Agents Pipeline Overview

The single entry point for turning a timestamped cooking transcript into a structured, bilingual, review-ready `Recipe` object is:

```python
from app.agents import run_recipe_agents  # or app.agents.pipeline
```

```python
def run_recipe_agents(
    transcript: Transcript,
    *,
    device_id: str = "local",
    source_language: Literal["en", "hi"] | None = None,
    display_language: Literal["en", "hi"] = "en",
) -> Recipe:
```

### Pipeline Stages

```mermaid
flowchart LR
    T[Transcript] --> E["1. ExtractionAgent\nextract_recipe()"]
    E --> U["2. UncertaintyDetector\ndetect_uncertainties()"]
    U --> R["3. Assemble Recipe\n(EN canonical + status)"]
    R --> TR["4. TranslatorAgent\ntranslate_recipe_to_hindi()"]
    TR --> OUT[Recipe with EN + HI]
```

1. **Extraction (`extract_recipe`)** — Uses Strands `Agent` with `structured_output_model=ExtractedRecipe` to produce canonical English `title`, `base_servings` / `base_servings_assumed` (defaults to `4` / `true` when unspoken), `ingredients[]`, and ordered `steps[]` with exact segment timestamps, verbatim `raw_phrase`, and sensory cues attached to the step whose completion they signal. Keeps all `LocalizedText.hi` fields `null`. Enforces the strict **"Ask, don't invent"** rule (never converts vague phrases like `"thoda sa"` or `"ek mutthi"` into numbers).
2. **Uncertainty Detection (`detect_uncertainties`)** — Inspects `ExtractedRecipe` + original `Transcript` with `structured_output_model=UncertaintyList`. Flags `vague_quantity`, `missing_quantity`, `unclear_step`, and `inconsistency` (explicitly blocking `audio_video_mismatch` for audio-only input and ignoring missing serving sizes). Validates target IDs exist, enforces 2–4 options per uncertainty, normalizes sequential IDs (`unc_1`, `opt_1`, ...), sets `state="open"` and `frame_t_s=null`, and links each `uncertainty.id` back onto the target ingredient or step's `uncertainty_ids`.
3. **Recipe Assembly** — Builds a Pydantic `Recipe` (`kind="recorded"`, `source_language` inferred from `transcript.language_code` if omitted, `media=None`, `summary=None`, `user_overrides=[]`, UTC `created_at`/`updated_at`) and computes `status` (`needs_review` if any uncertainty is `open`, else `ready`).
4. **Hindi Translation (`translate_recipe_to_hindi`)** — Extracts only translatable text fields and IDs into a compact payload and calls Strands `Agent` with `structured_output_model=HindiTranslationBundle` so IDs, numbers, timestamps, enums, and `null`s cannot drift. Writes natural Devanagari Hindi into every non-null `LocalizedText.hi` field (title, ingredients, notes, steps, cues, uncertainty questions/options, and transcript segment `translations.hi`).

### Reliability Rules Implemented (`technical-requirement.md §7`)

- **Per-stage timeout:** `45.0 s` (`STAGE_TIMEOUT_S` / `_AGENT_TIMEOUT_S`) via `ThreadPoolExecutor(max_workers=1)`.
- **Retries:** Up to 2 attempts per agent stage; validation / structured-output errors are fed back into the retry prompt once.
- **Safe fallbacks (no crash):**
  - Extraction failure → empty `Untitled Recipe` with `base_servings=4` (`assumed=True`) plus a fallback `inconsistency` uncertainty (`"Couldn't read this part clearly — please review the recording and confirm."`).
  - Uncertainty detection failure → attaches one fallback `inconsistency` uncertainty to the first step (or first ingredient).
  - Translation failure → keeps the canonical English `Recipe` intact.
- **Metadata-only logging:** INFO logs record stage name, attempt count, input/output sizes, item counts, and `latency_ms` without dumping full transcripts.

### Task Coverage

| Task ID | Summary |
|---|---|
| **T-11** | Shared Strands + Amazon Bedrock config (`config.py`) and full Pydantic v2 models (`models/recipe.py`) mirroring `backend-schema.md`. |
| **T-12** | `ExtractionAgent` (`extraction.py` + `prompts/extraction.md`) producing structured canonical English recipes with verbatim `raw_phrase` and timestamps. |
| **T-13** | `UncertaintyDetector` (`uncertainty.py` + `prompts/uncertainty.md`) producing normalized clarification cards with 2–4 options linked to targets. |
| **T-14** | Sensory cue-extraction rules & prompt tuning (`prompts/extraction.md`) ensuring cues attach to the step whose completion they signal and absent cues stay `null`. |
| **T-24** | `TranslatorAgent` (`translator.py` + `prompts/translator.md`) populating Devanagari Hindi via compact `HindiTranslationBundle` without drifting metadata. |
| **T-25** | End-to-end `run_recipe_agents(transcript)` orchestrator (`pipeline.py`) with timeouts, retries, fallbacks, and live runner (`backend/test_pipeline.py`). |

---

## 2. Files Created / Modified

### Committed in `d6a677d714ad4f8c9ae0f53bf4eb1b5e88b985f1` (15 files, +2,294 lines)

| File | Status | Purpose |
|---|---|---|
| `.gitignore` | Modified | Added `.env` and `backend/.env` so local AWS/Bedrock credentials are never committed. |
| `backend/app/models/recipe.py` | Added | Pydantic v2 enums and data models (`Recipe`, `Ingredient`, `Step`, `Uncertainty`, `Transcript`, `Media`, `LocalizedText`, etc.) mirroring `backend-schema.md §2, §3.2, §7`. |
| `backend/app/models/__init__.py` | Added | Public re-exports for all 26 recipe model classes and enums. |
| `backend/app/agents/__init__.py` | Added | Public re-exports for `run_recipe_agents`, individual agents, output models, `get_bedrock_model`, and `DEFAULT_TEMPERATURE`. |
| `backend/app/agents/config.py` | Added | Loads `backend/.env` via `python-dotenv` and returns a shared Strands `BedrockModel` (`temperature=0.2`). |
| `backend/app/agents/extraction.py` | Added | Implements `ExtractionAgent` (`extract_recipe`) and `ExtractedRecipe` with 45 s timeout, 1 retry, and metadata logging. |
| `backend/app/agents/uncertainty.py` | Added | Implements `UncertaintyDetector` (`detect_uncertainties`), `UncertaintyList`, target/option validation, ID normalization, and target linking. |
| `backend/app/agents/translator.py` | Added | Implements `TranslatorAgent` (`translate_recipe_to_hindi`) and `HindiTranslationBundle` with strict ID/null preservation checks. |
| `backend/app/agents/pipeline.py` | Added | Implements `run_recipe_agents(transcript)` chaining extract → detect → assemble → translate with timeouts, retries, and safe fallbacks. |
| `backend/app/agents/prompts/extraction.md` | Added | System prompt defining schema rules, no-invention rules, timestamp grounding, and sensory cue placement (T-14). |
| `backend/app/agents/prompts/uncertainty.md` | Added | System prompt defining vague/missing/unclear/inconsistency flagging rules, exclusions, and warm Bowly question/option tone. |
| `backend/app/agents/prompts/translator.md` | Added | System prompt enforcing everyday Devanagari Hindi, natural ingredient/unit terms, and exact ID/number/null preservation. |
| `backend/test_pipeline.py` | Added | End-to-end CLI runner that loads `fixtures/transcript.json`, calls `run_recipe_agents()`, writes `fixtures/output_recipe.json`, and prints summary + Hindi coverage. |
| `fixtures/transcript.json` | Added | Golden-path Hinglish Gajar ka Halwa transcript (`hi-IN`, 9 timestamped segments, 2.4 s – 133.2 s). |
| `fixtures/output_recipe.json` | Added | Live Bedrock-generated `Recipe` JSON output from running `backend/test_pipeline.py` on `fixtures/transcript.json`. |

### Local Untracked Scratch File

| File | Status | Purpose |
|---|---|---|
| `backend/test_bedrock.py` | Untracked | Early T-11 connectivity smoke test verifying Strands `BedrockModel` + `agent.structured_output()` (contains no hardcoded secrets; reads from `.env`). |

---

## 3. AWS Bedrock Configuration Details

The shared helper `get_bedrock_model()` in `backend/app/agents/config.py` loads `backend/.env` (falling back to standard `load_dotenv()` / process environment variables) and initializes Strands `BedrockModel`.

| Setting | Value Used |
|---|---|
| **AWS Bedrock Region** | `us-east-1` |
| **Model ID** | `us.amazon.nova-pro-v1:0` (Amazon Nova Pro cross-region inference profile) |
| **Default Temperature** | `0.2` (`DEFAULT_TEMPERATURE = 0.2`, satisfying `technical-requirement.md §7` `≤ 0.3`) |
| **Agent SDK** | Strands Agents SDK (`strands.Agent`, `strands.models.BedrockModel`) |

### Required `.env` Variable Names (Do NOT commit values)

Place these in `backend/.env` for local development (or supply via host environment / IAM role in deployment):

```dotenv
# Required by backend/app/agents/config.py
BEDROCK_REGION=us-east-1
BEDROCK_MODEL_ID=us.amazon.nova-pro-v1:0

# Standard AWS credentials used by boto3 / BedrockModel (omit when using IAM role or AWS profile)
AWS_ACCESS_KEY_ID=<your-access-key-id>
AWS_SECRET_ACCESS_KEY=<your-secret-access-key>
# AWS_SESSION_TOKEN=<optional-if-using-temporary-credentials>
```

> `config.py` raises an explicit `ValueError` if either `BEDROCK_MODEL_ID` or `BEDROCK_REGION` is missing. Optional keyword overrides (`temperature`, `model_id`, `region_name`) are also supported on `get_bedrock_model()`.

---

## 4. Live Verification Summary (`backend/test_pipeline.py` → `fixtures/output_recipe.json`)

The full pipeline was executed live against Amazon Bedrock (`us-east-1`, `us.amazon.nova-pro-v1:0`) using `fixtures/transcript.json` (9 `hi-IN` Hinglish segments for **Gajar ka Halwa**).

### High-Level Results

| Check | Result |
|---|---|
| **Title (EN / HI)** | `Gajar ka Halwa` / `गाजर का हलवा` |
| **Status** | `needs_review` (3 open uncertainties) |
| **Languages** | `source_language: "hi"`, `display_language: "en"` |
| **Base Servings** | `4` (`base_servings_assumed: true` — not spoken, no false uncertainty) |
| **Ingredients** | **6** extracted (3 exact, 2 vague, 1 missing — zero invented quantities) |
| **Steps** | **8** ordered steps with grounded `start_s` / `end_s` timestamps |
| **Sensory Cues** | **2** `visual` cues placed on the right completion steps; remaining 6 steps correctly `cue: null` |
| **Uncertainties** | **3** open clarification cards linked to `ing_4`, `ing_5`, `ing_6` |
| **Hindi Coverage** | **40 / 40** translatable fields populated in Devanagari script |

### Extracted Ingredients (6)

| ID | Ingredient (EN / HI) | Quantity | Verbatim `raw_phrase` | Note | `timestamp_s` | Linked Uncertainty |
|---|---|---|---|---|---|---|
| `ing_1` | Carrots / `गाजर` | `1.0 kg` (`exact`) | `ek kilo gajar` | — | `2.4` | — |
| `ing_2` | Ghee / `घी` | `3.0 tbsp` (`exact`) | `teen chammach ghee` | — | `10.5` | — |
| `ing_3` | Milk / `दूध` | `1.0 l` (`exact`) | `ek litre doodh` | — | `38.0` | — |
| `ing_4` | Sugar / `चीनी` | `null to_taste` (`vague`: `"thoda sa"`) | `Cheeni thoda sa` | — | `74.2` | `unc_1` |
| `ing_5` | Cardamom / `इलायची` | `null other` (`missing`) | `Elaichi kootkar` | `crushed` / `कुचला हुआ` | `86.5` | `unc_2` |
| `ing_6` | Cashews and almonds / `काजू-बादाम` | `null handful` (`vague`: `"ek mutthi"`) | `ek mutthi kaju-badam` | — | `112.0` | `unc_3` |

### Extracted Steps & Sensory Cues (8 steps, 2 visual cues)

| Order | ID | Stage | Time Range | `cue_type` | Cue (EN / HI) |
|---|---|---|---|---|---|
| 1 | `step_1` | `prep` | `2.4–7.8 s` | — | `null` |
| 2 | `step_2` | `heat` | `10.5–15.8 s` | — | `null` |
| 3 | `step_3` | `saute` | `18.2–33.4 s` | `visual` | `the color deepens and the raw smell goes away` / `रंग गहरा हो जाए और कच्ची खुशबू चली जाए` |
| 4 | `step_4` | `simmer` | `38.0–44.5 s` | — | `null` |
| 5 | `step_5` | `season` | `74.2–79.8 s` | — | `null` |
| 6 | `step_6` | `season` | `86.5–90.4 s` | — | `null` |
| 7 | `step_7` | `finish` | `112.0–116.8 s` | — | `null` |
| 8 | `step_8` | `finish` | `124.5–133.2 s` | `visual` | `the milk is absorbed and the ghee leaves the sides` / `दूध सोख जाए और घी किनारे छोड़ने लगे` |

### Flagged Uncertainties (3)

| ID | Type | Target | Evidence | Question (EN) | Options |
|---|---|---|---|---|---|
| `unc_1` | `vague_quantity` | `ingredient:ing_4` (Sugar) | `seg_6 @ 74.2 s` | Dadi said 'thoda sa' sugar. How much did she add? | `½ cup` (0.5), `¾ cup` (0.75), `Keep 'to taste'` |
| `unc_2` | `missing_quantity` | `ingredient:ing_5` (Cardamom) | `seg_7 @ 86.5 s` | Dadi didn't say how much cardamom to add. How much would you like to use? | `¼ tsp` (0.25), `½ tsp` (0.5), `2 pieces` (2.0), `Keep 'to taste'` |
| `unc_3` | `vague_quantity` | `ingredient:ing_6` (Cashews & almonds) | `seg_8 @ 112.0 s` | Dadi said 'ek mutthi' cashews and almonds. How much should we add? | `¼ cup` (0.25), `0.33 cup` (see note below), `Keep 'to taste'` |

### Hindi Field Coverage Breakdown (40 / 40)

- Title: `1/1` (`title.hi`)
- Ingredients: `7/7` (6 `name.hi` + 1 `note.hi` on `ing_5`)
- Steps: `10/10` (8 `text.hi` + 2 `cue.hi` on `step_3`, `step_8`)
- Uncertainties: `13/13` (3 `question.hi` + 10 `option.label.hi`)
- Transcript segments: `9/9` (`translations.hi`)
- **Total:** **`40/40`** populated (`summary` is `null` for recorded recipes)

### Minor Observation for Follow-Up (T-44)

- In `fixtures/output_recipe.json`, `unc_3` → `opt_2` has numeric value `{"value": 0.33, "unit": "cup"}`, but its generated label reads `"¼ cup"` / `"¼ कप"` instead of `"⅓ cup"` / `"⅓ कप"`. Worth tightening the option-label consistency check during T-44 prompt tuning / validation.

---

## 5. Backend Integration & Handoff Notes

### Quick Start (Orchestrator Integration)

Ensure commands/server run with `backend/` on `PYTHONPATH` (or working directory `backend/`) and `backend/.env` populated.

```python
import asyncio
from app.agents import run_recipe_agents
from app.models import Transcript

# 1. Build/validate Transcript from Amazon Transcribe output
transcript = Transcript(
    language_code="hi-IN",
    text=full_text,
    segments=segments,  # list[TranscriptSegment] with id, start_s, end_s, text, confidence
)

# 2. Run synchronously inside FastAPI BackgroundTasks, or offload in async code:
recipe = await asyncio.to_thread(
    run_recipe_agents,
    transcript,
    device_id=device_id,
    display_language=preferred_lang,  # "en" or "hi" (default: "en")
)

# 3. Attach BE-owned fields before saving to MongoDB
recipe.media = media_obj  # S3 audio/video keys, duration_s, captions, frames
doc = recipe.model_dump(mode="json", by_alias=True, exclude_none=False)
```

### Important Notes for Backend (T-22 / T-23)

- **Synchronous call:** `run_recipe_agents()` blocks while calling Bedrock (each stage has a 45 s timeout and up to 2 attempts). Use `asyncio.to_thread(...)` from `async def` functions or invoke it from a worker/background task so the FastAPI event loop stays responsive.
- **Stage-level progress updates (optional):** If the job orchestrator wants granular `jobs.stage` updates (`extracting` → `detecting_uncertainties` → `translating`), the individual functions are also exported from `app.agents`:
  - `extract_recipe(transcript) -> ExtractedRecipe`
  - `detect_uncertainties(extracted, transcript) -> list[Uncertainty]` (mutates `uncertainty_ids` on `extracted` in place)
  - `translate_recipe_to_hindi(recipe) -> Recipe` (returns a deep copy with `.hi` populated)
- **MongoDB `_id` alias:** `Recipe.id` is defined with `alias="_id"` and `ConfigDict(populate_by_name=True)`. Use `by_alias=True` when dumping for MongoDB insert/upsert, or pop/set `_id` explicitly.
- **Status contract:** `run_recipe_agents()` sets `recipe.status` to `needs_review` if any uncertainty has `state == "open"`, otherwise `ready`.
- **Standalone re-translate endpoint (`POST /recipes/{id}/translate`):** Can directly call `translate_recipe_to_hindi(recipe)` on an existing `Recipe` model.
- **Python dependencies needed in `backend/requirements.txt`:** Ensure `strands-agents`, `boto3`, `pydantic>=2`, and `python-dotenv` are included when Backend finalizes packaging.
- **Verification command:**
  ```powershell
  python backend/test_pipeline.py
  ```

---

## 6. Security Notes

- **Secrets excluded from Git:** `.gitignore` lines 125–126 explicitly ignore both `.env` and `backend/.env` (verified via `git check-ignore -v backend/.env`).
- **No hardcoded credentials:** No AWS keys, tokens, or secrets appear anywhere in source files, prompts, fixtures, or commit `d6a677d714ad4f8c9ae0f53bf4eb1b5e88b985f1`.
- **Production deployment recommendation:** Use an IAM instance role / task role (or AWS profile) in EC2 / App Runner rather than long-lived static `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` values. Never ship AWS credentials to the Flutter client.
- **Log hygiene:** Pipeline and agent `INFO` logs emit metadata only (counts, character lengths, attempt number, latency in ms, error class name) — full transcripts are never logged at `INFO` level, consistent with `technical-requirement.md §11`.
