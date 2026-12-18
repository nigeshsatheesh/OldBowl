# Old Bowl — Team Roles and Milestones

> **Doc set v1.2 · 18 Dec 2026 · Doc 7 of 7** · Build window **Fri 18 – Sun 20 Dec 2026 (IST)**
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> Task IDs `T-xx` and FR IDs come from `implementation-plan.md` and `project-requirement.md`.

---

## 1. Team structure (4 roles, fair split)

Fill in names in §2 on Day 1. Roles are designed so every member owns a **visible, demo-able** piece of the product and carries a similar workload (~26–30 hours of planned task time each, plus ~1 hour of shared setup).

| Role | Code | Mission (one line) |
|---|---|---|
| **Flutter Frontend & UX Lead** | **FE** | Make Old Bowl look and feel playful, colorful and effortless on a phone. |
| **Backend & Cloud Lead** | **BE** | Own the API, data, AWS services, job orchestration and deployment. |
| **AI Agents Lead** | **AI** | Turn transcripts and frames into trustworthy recipes, cues and advice — without inventing. |
| **Media Pipeline, QA & Demo Lead** | **MP** | Clean the audio/video, own deterministic logic and test data, and make the demo bulletproof. |

## 2. Role cards

| | **FE** | **BE** | **AI** | **MP** |
|---|---|---|---|---|
| **Team member** | _name_ | _name_ | _name_ | _name_ |
| **Owns (code)** | `app/` | `backend/app/{core,api,services,models}` | `backend/app/agents` | `backend/app/{media,lib}`, `fixtures/`, `scripts/`, assets, demo material |
| **Features (primary)** | S01–S10 UI, F7 UI, F6 UI, Cook Mode UI | F1 pipeline wiring, storage, F6/F7 APIs, F2 APIs, F3 API, **F4 video upload + pipeline integration (T-33)**, deployment | F1 extraction + cues, F1u uncertainty, F2 chatbot/taste/substitution/photo, F4 vision, F3 combiner | F1 denoise, F4/F5 frames and captions, F6 scaler, units/lexicon, QA, demo |
| **FRs led** | FR-01 (UI), 07 (UI), 08, 09 (UI), 10, 13–16 (UI), 22, 24 (UI) | FR-01, 03 (orchestration), 12, 17, 19 (persistence), 20 (endpoints), 23, 25, NFR-04/06 | FR-04, 05, 06, 11, 13–16, 18, 19, 23 | FR-02, 09 (logic), 17, 18 (sampling), 20, 21, NFR-01 |
| **Tasks** | T-15–17, 19–21, 36–40 | T-02–06, 18, 22, 23, 31–33, 41, 42, 49 | T-11–14, 24, 25, 28–30, 43, 44 | T-07–10, 26, 27, 34, 35, 45–48 |
| **Planned hours** | ≈ 30 | ≈ 28 | ≈ 26 | ≈ 28 |
| **Reviewer pair** | BE | FE | MP | AI |
| **Key skills** | Flutter, Riverpod, animation, i18n | FastAPI, MongoDB, S3, Transcribe, Docker/EC2 | Strands Agents, Bedrock, prompt design, evaluation | FFmpeg, Python, testing, design assets, storytelling |
| **Demo segment** | App tour + language switch + Cook Mode | Architecture + live pipeline stages + deployment | Uncertainty resolution + chatbot + vision mismatch | Noise-reduction before/after + golden-path story + Q&A |

**Visual design system ownership:** **FE** owns implementing the Old Bowl visual design system in Flutter (tokens, theme and the component library defined in `uiux-brief.md`, tasks T-15, T-16, T-40). **MP** creates the cartoon food illustrations, the Bowly mascot and other visual assets and delivers them (T-48); **FE** integrates the assets into the Flutter screens and verifies their rendering (T-19, T-40). MP does not implement UI. `uiux-brief.md` is the single source of truth for visual decisions.

*Balance rationale:* FE carries the most screens but gets BE's help on the data layer and MP's asset support; AI carries the most novel risk but has the cleanest scope; BE and MP carry integration and quality, so both have flexible hours to unblock others (see §6).

## 3. Responsibility matrix (R = does the work · A = accountable/final say · C = consulted · I = informed)

| Deliverable | FE | BE | AI | MP |
|---|---|---|---|---|
| Doc set maintenance (schema changes) | C | **A/R** | C | C |
| Flutter app, theme, screens | **A/R** | C | I | C (assets, copy) |
| API endpoints and DB | C | **A/R** | C | I |
| AWS (S3, Transcribe, Bedrock access), deployment | I | **A/R** | C | I |
| Agents and prompts, extraction quality | I | C | **A/R** | C |
| Uncertainty logic (no-invention rule) | C (UX) | C | **A/R** | C (lexicon) |
| Denoise, frames, captions | I | C | C | **A/R** |
| Video mismatch end to end: detected (T-30) → persisted (T-49) → shown in S05 (T-38) → value kept in Ingredients | R (UI) | R (persistence) | R (detection) | **A** (final end-to-end verification, T-45) |
| Scaler, units, lexicon | C | C | C | **A/R** |
| Test data (golden path), E2E, QA | C | C | C | **A/R** |
| Demo, README, submission package | C | C | C | **A/R** |
| Hindi/English copy | C | I | C (translation quality) | **A/R** |

## 4. Fairness rules

1. **Rotating duties** (every half-day, 4 slots): stand-up lead → merge captain (resolves PR queue) → integration tester (runs `e2e_golden.py`) → scribe (updates doc Changelog and task board). Rotation order FE → BE → AI → MP.
2. **Every role presents** a segment in the demo (§2).
3. **Credit and visibility:** each person's name goes next to their owned modules in the README and the pitch.
4. **Help is expected, not assigned as punishment:** cross-support follows `implementation-plan §5`; hours spent helping are logged and balanced next half-day.
5. **Late-night limits:** no one is scheduled past 23:00 on Day 2; Day 3 starts at 08:00 for everyone.

## 5. Milestones

Two milestones, matching the three-day deadline.

### ◆ Milestone 1 — "First Bite": core recipe pipeline in the app
**When:** **Sat 19 Dec 2026, 16:00 IST** (checkpoints: Fri 21:30 slice demo, Sat 12:30 dry-run)

**Scope:** F1, F1u, F6, F7 (UI + recipe content), recipe storage — i.e. FR-01–12, FR-25, NFR-02, NFR-06. **Audio only** — video upload, audio extraction from video and video verification all ship together in M2 (FR-17–22).

| Exit criterion | Owner | Check |
|---|---|---|
| Upload/record audio in app; stored in S3; job created | FE + BE | T-17, T-03 |
| Noise reduction + Transcribe with timestamps | MP + BE | T-07, T-04 |
| Structured recipe with **cues**; **no invented quantities** | AI | T-12–14, golden path |
| Three uncertainties generated; resolve/skip works in the app (Review screen) | AI + BE + FE | T-13, T-22, T-20 |
| Detail screen: checklist (persisted) + servings scaler (assumed baseline editable) + Steps with cue stickers (only where a cue exists) | FE + MP | T-21, T-10 |
| English ↔ Hindi toggle works on S02, S03, S04, S05, S06 and S10, recipe content in both (checked by `implementation-plan §7` item 8) | AI + FE | T-24, T-15 |
| Recipes saved/listed from MongoDB; originals in S3 | BE | T-22 |
| Golden-path E2E script passes; M1 checklist (`implementation-plan §7`) ticked | MP | T-26 |
| Runs on a real device or emulator against a reachable backend (local/tunnel is fine) | FE + BE | — |

**M1 demo (5 min, run by the integration tester):** upload → watch stages → three uncertainties appear: **resolve sugar and nuts, skip cardamom** → ticks and servings 4 → 8 (baseline shows "assumed") → switch to Hindi.
**Go/no-go:** Sat 16:00. If any *Must* criterion is red, M2 work pauses for the owners of that criterion until fixed (others continue); apply cuts from `implementation-plan §8`.

### ◆ Milestone 2 — "Full Thali": assistant, video intelligence and submission
**When:** feature freeze **Sun 20 Dec 11:00 IST**; **submission-ready Sun 20 Dec 14:00 IST** *(assumed; replace with the official cut-off and shift §7 backwards if earlier)*.

**Scope:** F2 (chat, taste tweaks, substitutions, photo check), F4 (video upload and audio extraction, frames, mismatch alert, captions), F5 (Cook Mode), F3 (optional), deployment, polish, demo — FR-13–24, FR-20 captions in both languages, NFR-01, NFR-04.

| Exit criterion | Owner | Check |
|---|---|---|
| Chatbot answers recipe questions in EN/HI | AI + BE + FE | T-28, T-31, T-36 |
| Taste preferences → from→to measurement suggestions; substitutions | AI + BE + FE | T-29, T-31, T-38 |
| Dish-photo check returns feedback linked to a step (*Should*) | AI + FE | T-28, T-36 |
| Video upload (S03 toggle) → audio extraction → frames → ingredient identification → **mismatch card** with chosen value persisted | BE + MP + AI + FE (verified by MP) | T-33, T-34, T-30, T-49, T-38 |
| Captions in both languages; Cook Mode synced to playback, cue highlighted | MP + FE | T-35, T-37 |
| Mix two recipes (*Could*) — otherwise formally dropped by Sat 22:00 | AI + BE + FE | T-43, T-32, T-39 |
| Backend deployed; app build installed on a phone talking to it | BE + FE | T-41, T-40 |
| Regression QA done (both languages, audio-only and video, failures) | MP | T-45 |
| README, backup demo video, pitch, two timed rehearsals | MP (+ all) | T-46, T-47 |

**Go/no-go:** Sun 11:00 freeze; Sun 13:30 final smoke test on the deployed build; Sun 14:00 submit.

## 6. Daily rhythm

| Day | Start | Key sessions | End |
|---|---|---|---|
| **Fri 18** | 10:00 stand-up + T-01 | 13:00 sync · 18:00 sync · 21:30 slice demo | 22:00 |
| **Sat 19** | 08:30 stand-up | 12:30 M1 dry-run · **16:00 M1 gate** · 22:00 mid-check | 23:00 (no later) |
| **Sun 20** | 08:00 stand-up | **11:00 freeze** · 13:30 smoke test · **14:00 submit** | after submission |

Meals/breaks: 30 min lunch, 30 min dinner, 10 min break per 2 hours.

## 7. Communication and decision rules

- One team channel + one task board with columns *Todo / In progress / In review / Done / Blocked*, cards named by `T-xx`.
- **Blocked > 30 minutes → post in the channel** with task ID, what you need and from whom.
- **Contract changes** (schema/endpoints) → post, edit `backend-schema.md`, add a Changelog row, notify all roles, update mocks/fixtures.
- **Scope changes** → only via the cut list (`implementation-plan §8`); decided by majority at a sync, BE breaks ties.
- **Final say by area:** UI/UX → FE; data/API/AWS → BE; AI behaviour/prompt → AI; quality/test/demo → MP.

## 8. Working with AI coding agents

- Each role uses its own agent sessions; every session starts with the **context pack** from `implementation-plan §9`.
- Agents work only inside their role's owned directories; cross-boundary changes become a PR comment or a task for the owning role.
- Agents never edit `backend-schema.md` directly — they propose changes to the BE role, who updates the doc and Changelog.
- Generated code must be reviewed by the paired reviewer (FE↔BE, AI↔MP) before merge.
- Keep prompts and generated artefacts reproducible: store prompts in `backend/app/agents/prompts/`, fixtures in `fixtures/`.

## 9. Definition of Done (applies to every task)

1. Meets the task's DoD in `implementation-plan.md` and the referenced FR acceptance criteria.
2. Field names/enums match `backend-schema.md`; user-visible text is localized (`en` + `hi`).
3. Tests or fixture run included and passing locally.
4. PR reviewed by the paired reviewer and merged to `main`; `main` still runs.
5. Task card moved to *Done* and Changelog updated if any contract changed.

## 10. Risk owners

| Risk | Owner | Early warning | Fallback |
|---|---|---|---|
| Transcribe quality on Hinglish | MP | Spike result Fri 14:00 | Force language hint; keep raw phrases; manual correction in Original tab |
| Bedrock access/quota | BE | T-11 fails Fri 12:00 | Alternate model ID; request access immediately |
| Extraction invents values | AI | Golden-path test shows non-null qualifier for "thoda sa" | Tighten prompt; add rule-based post-check using lexicon |
| Flutter time overrun | FE | M1 dry-run Sat 12:30 | BE/MP cross-support; drop Mix screen |
| Deployment issues | BE | T-41 not green by Sun 10:00 | Tunnel to a laptop backend |
| Demo failure | MP | Rehearsal 2 fails | Backup recording + fixtures-driven demo mode |
