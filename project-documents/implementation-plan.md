# Old Bowl — Implementation Plan

> **Doc set v1.2 · 18 Dec 2026 · Doc 6 of 7** · Build window **Fri 18 – Sun 20 Dec 2026 (IST)**
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> Roles: **FE** Flutter Frontend · **BE** Backend & Cloud · **AI** Agents · **MP** Media Pipeline, QA & Demo (see `team-roles-and-milestones.md`). Task IDs `T-xx` are the only IDs used in commits, PRs and agent prompts.

---

## 1. Working principles

1. **Contract first.** `backend-schema.md` is frozen at the end of T-01. Changes need a note in its Changelog and a ping to all roles.
2. **Mock first.** BE ships `GET /recipes/demo` (T-06) in the first hours so FE never waits for the pipeline.
3. **Vertical slice early.** By Day 1 night, a golden-path audio file must go *upload → recipe JSON* via a script, and the app must render the mock recipe. Everything after is widening the slice.
4. **Protect the core.** F1, F1u (uncertainties), F6, F7 and the F2 chat are never cut. Cut order if behind: F3 → FR-16 photo check → FR-20/22 polish → FR-19 (see §8).
5. **Small PRs, merged often** (§6). Main branch must always run.
6. **Ask, don't invent** applies to us too: if a requirement is unclear, check the docs, then ask in the team channel; don't silently diverge.

## 2. Time plan (all times IST)

| Block | Window | Goal |
|---|---|---|
| **Day 1 — Fri 18 Dec** | 10:00–22:00 | Setup, spikes, skeletons, vertical slice (script-level) |
| Day 1 sync | 13:00 (15 min) · 18:00 (15 min) · 21:30 (30 min demo of slice) | |
| **Day 2 AM — Sat 19 Dec** | 08:30–16:00 | Finish **M1** features end-to-end in the app |
| **◆ M1 gate** | **Sat 19 Dec, 16:00** | Audio → reviewed recipe → checklist/scaler → EN/HI (see milestones doc) |
| **Day 2 PM** | 16:00–23:00 | M2 features: chat, taste, substitutions, video, Cook Mode |
| **Day 3 AM — Sun 20 Dec** | 08:00–11:00 | Remaining M2 features (combine), deploy staging |
| **◆ Feature freeze** | **Sun 20 Dec, 11:00** | No new features after this; fixes, polish, QA, demo prep only |
| **◆ M2 gate (submission-ready)** | **Sun 20 Dec, 14:00** *(assumed; adjust to the real cut-off)* | Final build deployed, demo rehearsed, README + backup video done |

## 3. Task list

Legend — Pri.: **M**/**S**/**C**. Est. in hours. "DoD" = definition of done.

### Day 1 — Setup, spikes, skeletons (→ part of M1)

| ID | Owner | Task | Est. | FR/NFR | Depends | DoD |
|---|---|---|---|---|---|---|
| T-01 | ALL | Create monorepo (`technical-requirement §3`), branches, `.env.example`, AWS/Atlas access, shared channel, freeze v1.0 of docs | 1 each | — | — | Everyone can run `backend` and `app` hello-world; AWS + Atlas reachable. |
| T-02 | BE | FastAPI skeleton: config, device-id dependency, error envelope, Mongo (`motor`) connection, `GET /health`, Pydantic models from schema | 2 | NFR-06 | T-01 | `/health` green; models match `backend-schema §7`. |
| T-03 | BE | S3 service: presigned PUT/GET, key builder per schema §4, multipart upload handling | 1.5 | FR-01, NFR-04 | T-02 | Audio upload via API stores `raw/audio.*` (video storage is added in T-33, M2). |
| T-04 | BE | Transcribe service: start job, poll, parse JSON → `segments[]` | 2 | FR-03 | T-03, T-09 | Parser unit-tested on a real output. |
| T-05 | BE | Job orchestrator: `jobs` collection, stage updates, `BackgroundTasks` pipeline runner, retry endpoint | 2.5 | NFR-02, 06 | T-02 | `GET /jobs/{id}` reports stages (stubs allowed). |
| T-06 | BE | **Mock endpoints**: `GET /recipes/demo`, `GET /recipes/demo-combined` (combined recipe with `summary`), stubbed `POST /recipes`/`GET /recipes` returning fixture | 1 | — | T-02 | FE can fetch a full Recipe JSON. |
| T-07 | MP | `media/denoise.py`: FFmpeg + RNNoise (`arnndn`) + loudnorm → 16 kHz mono WAV; fallback to normalise-only | 2.5 | FR-02 | T-01 | Function `denoise(in_path, out_path)`; tested on sample. |
| T-08 | MP | `media/video.py` + `frames.py`: extract audio from video; uniform frame sampling (`FRAME_COUNT`) — standalone utilities, wired into the pipeline in M2 (T-33) | 2 | FR-17 | T-01 | Frames + audio produced from a sample video. |
| T-09 | MP | **Golden-path media**: record dadi-style Hinglish audio (and video) per `project-requirement §10`; spike Transcribe settings (en-IN / hi-IN / identify) with and without denoise; commit `fixtures/` | 1.5 | FR-03 | T-07 | Chosen Transcribe config noted in `config.py`; `fixtures/transcript.json` saved. |
| T-10 | MP | `lib/units.py` + `lib/scaler.py` (+ unit tests): scaling, fractions, vague passthrough | 2 | FR-09 | T-02 | `pytest` passes: 2→4 doubles exact, vague unchanged. |
| T-11 | AI | Strands + Bedrock setup, verify model access, one `structured_output` call; define extraction Pydantic models | 2 | NFR-03 | T-01 | Validated object returned from Bedrock. |
| T-12 | AI | **ExtractionAgent** v1: ingredients, steps, cues, timestamps from `fixtures/transcript.json` | 3.5 | FR-04, 05 | T-11, T-09 | Matches `expected_recipe.json` on key fields. |
| T-13 | AI | **UncertaintyDetector**: vague/missing/inconsistent → uncertainties with questions + options | 2.5 | FR-06 | T-12 | Golden path yields sugar, cardamom, nuts uncertainties. |
| T-14 | AI | Cue-extraction evaluation: check carrot-colour cue attaches to the right step; tune prompt | 1 | FR-05 | T-12 | Cue present and correctly placed. |
| T-15 | FE | Flutter scaffold: routing, Riverpod, ARB (en/hi), device-id, `API_BASE_URL`; **theme per `uiux-brief §2–4, §11`**: `lib/theme/tokens.dart` with the new palette (Sunshine #FFDD00, Lagoon #78C4C2, Sand #FFF0BD, Coral #F5800D, Sea #528CDA, Black, White + derived tints), fonts (Baloo 2 / Nunito / Noto Sans Devanagari), outline + hard-shadow tokens, Material 3 theme overrides | 3 | NFR-05 | T-01 | App launches on a **Sand** scaffold; `tokens.dart` contains the seven official base colours plus only the derived tints and the Black @ 60 % token approved in `uiux-brief §2` — no arbitrary additional hues; fonts load in English and Hindi; locale switch works. |
| T-16 | FE | Shared component library — **exactly the `uiux-brief §7` table**: `BowlyButton`, `StickerCard`, `PopChip`, `BowlyInput`, `BowlyProgress`, `StageProgress`, `BowlyNavBar`, `RecipeCard`, `CueSticker`, `VagueBadge`, `AssumedBadge`, `QuantityText`, `ServingsStepper`, `ChecklistTile`, `UncertaintyCard`, `ChatBubble`, `LangToggle`, `EmptyState`, `BowlyDialog`, `BowlyToast`. Screen tasks (T-19, T-20, T-21, T-36, T-37) compose these widgets with data. | 4 | — | T-15 | Widget gallery shows each component in the states that are meaningful for it (per `uiux-brief §7`; no artificial states). Acceptance: new palette only (via `OB.*` tokens, explicit `ColorScheme` per `uiux-brief §11` — no `fromSeed` — with a theme-audit test that every colour role maps to an `OB.*` token); 3 px black outlines; hard offset black shadows (4/3 px, no blur); consistent radii (20 / 16 / pill); playful press animation on buttons; English and Hindi text render without clipping; every touch target ≥ 48 dp; layouts verified at ≈ 360×640 and ≈ 393×852 dp with Hindi text and 1.3× text scale without overflow; state never conveyed by colour alone; names match `uiux-brief §7` exactly. |
| T-17 | FE | S01 Welcome, S02 Home, S03 Add Recipe (record/pick **audio**, upload via multipart; the video toggle is hidden in M1 and enabled in T-38) | 3 | FR-01, 10, 12 | T-15, T-06 | Home lists mock recipes; Add screen records/picks audio and posts. |
| T-18 | BE (+FE 0.5) | Export `/openapi.json`; generate/validate Dart models & API client with FE | 1.5 | — | T-02, T-06 | Dart models compile and parse the demo recipe. |

**Day 1 exit (21:30):** golden-path script `scripts/e2e_golden.py` produces a recipe JSON (stages may be partly manual); the app renders `GET /recipes/demo`.

### Day 2 AM — Finish M1

| ID | Owner | Task | Est. | FR/NFR | Depends | DoD |
|---|---|---|---|---|---|---|
| T-19 | FE | S04 Processing: polling, stage copy, `StageProgress` (bar), animation, failure card + retry | 1.5 | NFR-02, 06 | T-05, T-17 | Stage text follows real job stages. |
| T-20 | FE | S05 Review: `UncertaintyCard`, evidence ▶ play, options/custom/skip, `StageProgress` dots, confetti | 2 | FR-07 | T-13, T-22 | Resolving all items → recipe `ready` → S06. |
| T-21 | FE | S06 Detail: Ingredients tab (checklist + servings stepper with "assumed" badge and editable baseline), Steps tab (cue stickers only where a cue exists), Original tab for recorded recipes (player + transcript), edit quantity/note sheet | 2 | FR-08, 09, 25 | T-22 | Checklist persists; scaler matches `/scale`; assumed baseline is editable. |
| T-22 | BE | Recipes endpoints: list/get/patch (`title`, `display_language`, `base_servings`, ingredient `name`/`quantity`/`note`)/delete, uncertainty resolve/skip semantics (schema §8), progress GET/PUT, `/scale` (uses `lib/scaler`) | 2.5 | FR-07–09, 12, 25 | T-02, T-10 | All endpoints behave per schema; status recompute correct. |
| T-23 | BE | Wire real pipeline: S3 → denoise → Transcribe → agents → save; translation stage; `POST /recipes/{id}/translate` | 2 | FR-10, 11 | T-04, T-05, T-07, T-24, T-25 | Real **audio** upload yields a `needs_review` recipe in the app (video handling starts in T-33). |
| T-24 | AI | **TranslatorAgent** EN→HI (all `LocalizedText`, segments for captions) | 1.5 | FR-11 | T-12 | Every field has `hi`; Devanagari correct. |
| T-25 | AI | Compose pipeline functions the orchestrator calls (`extract → detect → translate`), with retries/timeouts/fallbacks | 1.5 | NFR-03 | T-12, T-13 | Single `run_recipe_agents(transcript) -> Recipe` entry point. |
| T-26 | MP | E2E harness `scripts/e2e_golden.py` + Flutter-side checklist; run golden path daily; log bugs to the team board | 3 | NFR-01 | T-23 | Script passes and prints stage timings. |
| T-27 | MP | `lib/lexicon.py`: Hindi number words, vague phrases (shared with AI prompts), unit aliases | 1.5 | FR-06 | T-10 | Used by UncertaintyDetector and units tests. |
| T-48 | MP | **Illustration pack** per `uiux-brief §6`, in priority order: **(1)** Bowly + expressions, S02 empty-state illustration, S04 processing illustration/Lottie (needed for M1); **(2)** remaining ~12 food/tool illustrations, success/error scenes, S01 hero (by M2); thick-black-outline cartoon style, original and license-safe; temporary emoji/placeholders allowed for tier 2 until the core pipeline works; **EN/HI copy review** of ARB files. MP creates and delivers assets; FE integrates them into screens and verifies rendering (T-19, T-40) | 3.5 | NFR-05 | T-15 | Tier-1 assets in `app/assets` (SVG/PNG, consistent style) before the Sat 12:30 M1 dry-run; tier-2 by Sat 22:00; copy reviewed. |

**◆ M1 gate (Sat 19 Dec 16:00):** see `team-roles-and-milestones.md §5`.

### Day 2 PM / Day 3 AM — M2 features

| ID | Owner | Task | Est. | FR | Depends | DoD |
|---|---|---|---|---|---|---|
| T-28 | AI | **CookingChatAgent** + tools (`get_recipe`, `scale_recipe`, `get_step`, `suggest_substitution`, `apply_taste_preferences`, `check_dish_photo`) | 3 | FR-13, 16 | T-25 | Answers recipe questions in EN/HI with step references. |
| T-29 | AI | **Taste + Substitution agents** (`CustomiseResult`, `SubstitutionResult`) | 2.5 | FR-14, 15 | T-28 | "less sweet" → concrete from→to changes. |
| T-30 | AI | **VisionVerifierAgent**: frame ingredient/stage identification, mismatch uncertainties (`audio_video_mismatch`) | 3 | FR-18, 19 | T-33, T-34 | Audio 3 tbsp vs video ≈2 tbsp produces a mismatch card. |
| T-31 | BE | Chat endpoint (multipart + photo to S3), sessions, history, `/customise`, `/substitutions` | 2.5 | FR-13–16 | T-28, T-29 | Endpoints return schema-valid payloads. |
| T-32 | BE | `/users/me` preferences, `/recipes/combine` (returns `summary`; `media`/`transcript` null) | 2 | FR-14, 23 | T-43 (agent) | Preferences persist; combine returns a Recipe. |
| T-33 | BE | **Video ingestion**: accept the `video` part in `POST /recipes`, store `raw/video.*`, extract audio (T-08 utilities) and run the normal audio pipeline, store initial uniform frames in S3, `media-url`, captions endpoint | 1.5 | FR-17, 20 | T-08, T-35 | Video upload is accepted and stored; the audio pipeline runs on its audio; initial frames and captions are available. |
| T-49 | BE | **Video verification integration**: in the `verifying_video` stage run T-34 → T-30, persist `media.frames[]` and `audio_video_mismatch` uncertainties, set status `needs_review`, apply resolutions per `backend-schema §8.4` | 1.5 | FR-19 | T-30, T-33, T-34 | A planted audio/video mismatch is stored, returned by `GET /recipes/{id}`, shown in S05 (T-38), and the chosen value still shows in the Ingredients tab after reopening the recipe. |
| T-34 | MP | **Stage-aligned frame sampling** (per step midpoint + quantity timestamps) and step `start_s/end_s/stage` checks | 3 | FR-18, 21 | T-12, T-33 | ≤ 8 frames chosen at meaningful moments. |
| T-35 | MP | Captions: segments → WebVTT (EN/HI) | 1.5 | FR-20 | T-24 | Valid `.vtt` plays in the app. |
| T-36 | FE | S08 Chat: bubbles, quick replies, customise/substitution/photo result cards, photo picker | 3 | FR-13–16 | T-31 | Full chat round trip works. |
| T-37 | FE | S07 Cook Mode: player (video/audio), step sync by time, captions, cue highlight, next/prev, checklist drawer | 4 | FR-20–22 | T-33, T-35 | Steps highlight with playback; tap seeks. |
| T-38 | FE | S10 Settings (language, taste prefs) + substitution bottom sheet + mismatch card variant in S05 + enable the **video toggle in S03** (FR-17) | 2.5 | FR-14, 15, 17, 19 | T-32, T-33, T-49 | Preferences saved and used by chat; a video chosen in S03 uploads successfully. |
| T-39 | FE | S09 Mix Two Recipes *(Could)*, incl. merge `summary` preview; S06 hides the Original tab for combined recipes | 2.5 | FR-23, 24 | T-32, T-43 | Combined recipe saved and opens in S06. |
| T-43 | AI | **CombinerAgent** *(Could)* | 2 | FR-23 | T-25 | New recipe with `summary` of merge choices. |

### Day 3 — Stabilise, deploy, demo

| ID | Owner | Task | Est. | DoD |
|---|---|---|---|---|
| T-40 | FE | Polish: empty/error/offline states, motion, haptics, Hindi layout pass, app icon/splash, release build | 2 | No overflow in Hindi or at 1.3× text scale on a small (≈ 360×640 dp) and a standard (≈ 393×852 dp) phone; illustration assets from T-48 integrated and rendering correctly; builds installable APK (and web/desktop fallback). |
| T-41 | BE | Deploy (Docker → EC2/App Runner or tunnel fallback), env/secrets, restrict `CORS_ORIGINS` to the deployed origins (no `*`), S3 CORS, smoke test | 3.5 | App on a real phone talks to the deployed API. |
| T-42 | BE | Hardening: size/type validation, timeouts, error codes, idempotent retry, logs | 2 | Error cases show friendly messages. |
| T-44 | AI | Prompt tuning and evaluation on golden path (+ 1–2 extra recordings); regression of extraction/uncertainty/chat | 3 | ≥ 90 % ingredient capture; no invented quantities. |
| T-45 | MP | Full regression QA (both languages, audio-only and video, failure cases); bug triage | 3 | Checklist §7 fully ticked or knowingly waived. |
| T-46 | MP | Demo script, rehearsal, backup screen-recording, pitch slides/one-pager | 3 | Two timed rehearsals; backup video exported. |
| T-47 | MP | README (setup, env, run, architecture diagram, team), submission packaging | 1 | Fresh clone runs following README. |

## 4. Dependency map (critical path in bold)

```mermaid
flowchart LR
  T01[T-01 Setup] --> T02[T-02 API skeleton]
  T01 --> T11[T-11 Strands/Bedrock]
  T01 --> T15[T-15 Flutter scaffold]
  T01 --> T07[T-07 Denoise]
  T07 --> T09[T-09 Golden media + STT spike]
  T09 --> T12[T-12 ExtractionAgent]
  T11 --> T12 --> T13[T-13 Uncertainty]
  T02 --> T06[T-06 Mock API] --> T17[T-17 Home/Add]
  T15 --> T16[T-16 Components] --> T17
  T12 --> T25[T-25 Agent pipeline]
  T13 --> T25 --> T23[T-23 Real pipeline wired]
  T04[T-04 Transcribe] --> T23
  T05[T-05 Orchestrator] --> T23
  T23 --> T19[T-19 Processing] --> T20[T-20 Review] --> T21[T-21 Detail]
  T21 --> M1((M1))
  M1 --> T28[T-28 Chat agent] --> T31[T-31 Chat API] --> T36[T-36 Chat UI]
  M1 --> T33[T-33 Video ingestion] --> T34[T-34 Stage-aligned frames] --> T30[T-30 Vision] --> T49[T-49 Verification integration] --> T38[T-38 Mismatch card + video toggle]
  T33 --> T37[T-37 Cook Mode]
  T35[T-35 Captions] --> T37
  T38 --> M2
  T36 --> M2((M2))
  T37 --> M2
```

**Critical path:** T-07 → T-09 → T-12 → T-13 → T-25 → T-23 → T-19/20/21 → **M1** → T-28 → T-31 → T-36 → **M2**. Anyone who is blocked or idle on this path pings the owner and offers help (§5).

## 5. Daily synchronisation and cross-support

- **Stand-ups (10 min):** Day 1 10:00 · Day 2 08:30 · Day 3 08:00. Each person: done / next / blocked.
- **Integration checkpoints:** Day 1 21:30 (slice demo) · Day 2 12:30 (M1 dry-run) · Day 2 22:00 (M2 mid-check) · Day 3 11:00 (freeze).
- **Cross-support rules (fairness and load balancing):**
  - BE finishes lighter on M2 → takes the **FE data layer** (Riverpod repositories) for chat and Cook Mode (T-36/T-37) when free.
  - AI finishing early → reviews all prompts/copy for Hindi quality and helps MP with QA datasets.
  - MP, after T-35 → helps FE with Cook Mode caption rendering and asset integration.
  - FE blocked on API → uses `GET /recipes/demo` and fixtures; never waits.
- Any change to the schema or a task owner is announced in the channel and recorded in the doc Changelog.

## 6. Git, environments and code-review workflow

- Branches: `main` (always runnable) · `feat/T-xx-short-name`. Commit message: `T-xx: what changed`.
- Pull requests ≤ ~300 changed lines, reviewed by the paired reviewer within 30 minutes: **FE ↔ BE**, **AI ↔ MP**. Reviewer checks: matches `backend-schema`, tests/fixtures, no secrets, no invented data paths.
- CI is optional; at minimum `pytest` and `flutter analyze` run locally before pushing.
- Environments: `local` (each dev) and `demo` (deployed, T-41). One shared S3 bucket and Atlas DB; use `device_id` prefix `dev-<name>` for test data, and `device_id` `demo-device` for the demo.

## 7. Test and acceptance checklists

**M1 checklist (T-26 runs this):**
1. Upload golden-path audio → job moves through stages → `needs_review`.
2. Transcript has timestamps; clean audio plays.
3. Ingredients/steps extracted; **carrot cue present on the sauté step**.
4. Sugar, cardamom, nuts flagged; none invented.
5. Resolve sugar and nuts, **skip cardamom** (it shows "to taste") → recipe `ready`.
6. Checklist ticks persist after app restart.
7. Servings 4 → 8 doubles exact quantities; vague items say adjust to taste; the baseline shows an "assumed" badge and can be edited.
8. Toggle English ↔ Hindi on **S02, S03, S04, S05, S06 and S10**; no re-processing; Devanagari renders; if translation fails, the English text stays and **Retry** is shown.
9. Failure path: corrupt file → friendly error + retry.

**M2 checklist (T-45):**
1. Chat answers a step question; "less sweet" returns from→to changes; substitution for an unavailable ingredient.
2. Dish photo returns `photo_feedback` linked to a step.
3. Video upload: frames analysed; planted mismatch (audio 3 tbsp vs video ≈2) shows a mismatch card; chosen value is persisted and still shown in the Ingredients tab after reopening the recipe.
4. Cook Mode follows playback; captions in both languages.
5. (Optional) Mix two recipes → saved combined recipe.
6. Deployed backend reachable from a physical phone; cold start ≤ 90 s for the golden path.

## 8. Contingency and cut list

| If we are behind at… | Cut / simplify |
|---|---|
| M1 (19 Dec 16:00) | Hindi translation of captions deferred; edit-quantity sheet (FR-25) reduced to override-only; processing animation → static. |
| 19 Dec 22:00 | Drop **F3 Mix recipes** (T-39, T-43, combine endpoint). |
| 20 Dec 08:00 | Drop dish-photo check (FR-16); keep text chat. |
| 20 Dec 11:00 | Video features degrade gracefully: keep frame analysis only for flagged ingredient mismatches; Cook Mode uses audio sync only. |
| Bedrock/vision unavailable | VisionVerifier returns "couldn't verify"; F4 demoed with a pre-recorded result stored in fixtures (declared as such in the demo). |

## 9. Handoff protocol for AI coding agents

Each role runs its own AI coding agent(s). To keep outputs consistent:

1. **Context pack for every agent session** (paste/attach): `backend-schema.md` + the doc(s) for that role (FE: `app-flow`, `uiux-brief`; BE: `technical-requirement`; AI: `technical-requirement §7`, `project-requirement §10`; MP: `technical-requirement §5, §8`) + the task row from §3.
2. **Prompt template:** "Implement `T-xx` from `implementation-plan.md`. Follow `backend-schema.md` exactly for field names and enums. Touch only: `<owned directories>`. Add/adjust tests. Do not change the schema; if you believe it must change, stop and report."
3. **Owned directories:** FE `app/`; BE `backend/app/{core,api,services,models}`; AI `backend/app/agents`; MP `backend/app/{media,lib}`, `fixtures/`, `scripts/`, `app/assets/` (assets only), `docs/` demo files.
4. **Output rules:** type-hinted Python, null-safe Dart, no hard-coded secrets, no invented fields, LocalizedText for all user-visible strings.
5. **Definition of done per task:** DoD column met + tests/fixtures pass + PR opened with `T-xx` in title + doc Changelog updated if any contract moved.
