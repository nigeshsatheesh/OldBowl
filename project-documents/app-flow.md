# Old Bowl — App Flow

> **Doc set v1.2 · 18 Dec 2026 · Doc 4 of 7**
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> Screens `S01–S10` are referenced by `uiux-brief.md`, `implementation-plan.md` and task IDs. Endpoints and fields are defined in `backend-schema.md`.

---

## 1. Screen inventory

| ID | Screen | Purpose | Milestone | FR |
|---|---|---|---|---|
| S01 | Welcome / Language | First launch: mascot intro, choose English / हिन्दी | M1 | FR-10 |
| S02 | Home — "My Bowl" | Shelf of saved recipes + big "Add dadi's recipe" button | M1 | FR-12 |
| S03 | Add Recipe | Record or upload audio (primary); optional video toggle appears from M2; language, title | M1 (audio) / M2 (video) | FR-01 / FR-17 |
| S04 | Cooking Up Your Recipe (Processing) | Stage-aware progress with playful animation | M1 | NFR-02 |
| S05 | Review — "Dadi said thoda sa…" | Resolve uncertainties one card at a time | M1 | FR-06, 07, 19 |
| S06 | Recipe Detail | Tabs: **Ingredients** (checklist + servings) · **Steps** (with cue stickers) · **Original** (audio/video + transcript; recorded recipes only — combined recipes show **How we mixed it** instead) | M1 | FR-04, 05, 08, 09, 25 |
| S07 | Cook Mode | Big-type step view synced to playback time, captions, cue highlight | M2 | FR-20–22 |
| S08 | Ask Bowly (Chat) | Chatbot, photo check, taste tweaks, substitutions | M2 | FR-13–16 |
| S09 | Mix Two Recipes | Pick two recipes → AI merge → customise | M2 (optional) | FR-23, 24 |
| S10 | Settings | Language, taste preferences, about | M1 (language) / M2 (taste) | FR-10, 14 |

## 2. Global navigation

```mermaid
flowchart TD
  S01[S01 Welcome/Language] --> S02[S02 Home]
  S02 -->|Add recipe| S03[S03 Add Recipe]
  S03 -->|Submit| S04[S04 Processing]
  S04 -->|needs_review| S05[S05 Review]
  S04 -->|ready| S06[S06 Recipe Detail]
  S04 -->|failed| S03
  S05 -->|all resolved/skipped| S06
  S02 -->|tap recipe: needs_review| S05
  S02 -->|tap recipe: ready| S06
  S06 -->|Start cooking| S07[S07 Cook Mode]
  S06 -->|Ask Bowly| S08[S08 Chat]
  S07 -->|Ask Bowly| S08
  S02 -->|Mix recipes| S09[S09 Mix Two Recipes]
  S09 --> S06
  S02 --> S10[S10 Settings]
```

- Bottom navigation (3 items): **My Bowl (S02)**, **Add (S03, centre big button)**, **Settings (S10)**.
- Language toggle chip (EN | हि) is available in the top bar of **every screen from S02 to S10** (S01 is itself the language chooser); switching never triggers reprocessing (both languages are stored).
- Device ID: generated on first launch, persisted in secure storage, sent as `X-Device-Id`.

## 3. Primary user flows

### Flow A — Golden path (audio → cook) · M1
1. S01: user picks language → `PUT /users/me {language}` → S02.
2. S02 (empty state: "Your bowl is empty — add dadi's first recipe!") → **Add**.
3. S03: user **records** or **picks a file** → optional title → *(M2 only — hidden in M1 builds)* optional "I also have a video" → **Cook it up!** → `POST /recipes` (multipart).
4. S04: poll `GET /jobs/{job_id}` every 2 s. Stage copy: *Cleaning the kitchen noise → Listening to dadi → Reading the recipe → Spotting the "thoda sa"s → Translating → Plating up*.
5. Result:
   - `needs_review` → S05.
   - `ready` → S06.
   - `failed` → inline error card with **Try again** (`POST /jobs/{id}/retry`) / **Change file** (back to S03).
6. S05: for each open uncertainty show a card (question, evidence snippet with "▶ hear dadi" playing the segment at `evidence.timestamp_s`, option chips, custom input, **Skip**). Each action → `PATCH /recipes/{id}/uncertainties/{uid}`. Progress dots "2 of 3 sorted". When none are open → confetti → S06.
7. S06 — Ingredients tab: servings stepper (2/4/6/8, custom) → `POST /recipes/{id}/scale` (client may cache); checklist taps → `PUT /recipes/{id}/progress` (debounced 500 ms). Vague quantities show "adjust to taste 🤏".
8. S06 — Steps tab: numbered cards with **cue stickers** (e.g. "👀 Carrots should turn deeper orange…"). Tapping a step with `start_s` plays that audio segment.

### Flow B — Language switch · M1
Any screen from S02 to S10 → toggle EN/हि → app locale and `recipe.display_language` update locally; text fields read `{en|hi}` (fall back to `en` if `hi` is null, with a small "translating…" chip and a call to `POST /recipes/{id}/translate`). Preference saved via `PUT /users/me`. **If the translate call fails or takes longer than 15 s,** the English text stays, the "translating…" chip is replaced by "Hindi isn't ready — **Retry**", and tapping Retry calls `POST /recipes/{id}/translate` again; the app never shows a permanent "translating…" state.

### Flow C — Cook Mode (F5) · M2
1. S06 → **Start cooking** → S07 (screen stays awake).
2. Player: video if `media.video_s3_key` else cleaned audio (via `GET /recipes/{id}/media-url`).
3. Current step = step whose `[start_s, end_s]` contains playback time; step card + cue sticker highlight; captions (WebVTT) shown for the selected language.
4. User can tap **Next/Previous step** (seeks playback to `start_s`), **Replay this step**, or **Ask Bowly** (opens S08 with current step as context).
5. Ingredient mini-checklist drawer available (same progress state as S06).

### Flow D — Chat, taste, substitutions, photo check (F2) · M2
1. S08 opens with greeting + quick replies: *"Make it less sweet" · "I don't have an ingredient" · "Check my dish 📸" · "Why this step?"*.
2. Text → `POST /recipes/{id}/chat`. Reply renders as chat bubble + quick reply chips.
3. **Taste tweak:** chip or typed preference → `POST /recipes/{id}/customise` → result card listing changes with from→to quantities and **Apply** (→ `PATCH /recipes/{id}`) / **Not now**.
4. **Substitution:** "I don't have X" → user picks ingredient → `POST /recipes/{id}/substitutions` → options cards; **Use this** applies the substitute via `PATCH /recipes/{id}` (ingredient `name`, `quantity` and/or `note` — all supported PATCH fields).
5. **Photo check:** camera/gallery → sent in the chat call as `photo` → bubble with `photo_feedback` (✅ on track / 🤔 not sure / ⚠️ check this) linked to the matched step.

### Flow E — Video verification (F4) · M2
Processing S04 shows extra stage "Watching the video…". Mismatch uncertainties (`audio_video_mismatch`) appear in S05 as special cards: thumbnail of the frame, "Dadi said **3 tbsp** butter — the video looks like **≈2 tbsp**", chips **Audio: 3 tbsp / Video: ~2 tbsp / My own**. Wording always hedged ("looks like"). The chosen answer is saved through `PATCH /recipes/{id}/uncertainties/{uid}` (`resolve` with the option's `option_id`, or `custom` for "My own"); the backend writes it into the ingredient's `quantity` (`source: "user"`), so the Ingredients tab, checklist and servings scaler show the chosen value afterwards, not the original.

### Flow F — Mix two recipes (F3, optional) · M2
S02 → **Mix recipes** → S09: pick two saved recipes (cards with checkmarks) → optional taste text → **Mix it!** → `POST /recipes/combine` → preview with the localized **`recipe.summary`** of what was merged → editable ingredient quantities (steppers) → **Save** (`PATCH`) → S06.

## 4. Screen specs

> **Visual system:** All screens S01–S10 must follow the visual system defined in `uiux-brief.md`. Use the official Old Bowl palette (Sunshine, Lagoon, Sand, Coral, Sea, Black, White), rounded cards with bold black outlines, hard offset shadows, cartoon-style cooking illustrations and playful, friendly interactions. Screen descriptions below define **functionality and layout**; `uiux-brief.md` controls **visual styling** and the component names.

### S02 Home — My Bowl
- **Elements:** greeting with mascot, recipe cards (title in selected language, status badge `Needs your input` / `Ready` / `Cooking up…`, thumbnail emoji/colour from title hash), floating "Mix recipes" chip (hidden until ≥ 2 ready recipes), bottom nav.
- **Data:** `GET /recipes` on open and pull-to-refresh.
- **States:** loading (skeleton bowls) · empty (mascot + CTA) · error (retry) · processing recipe card polls its job.

### S03 Add Recipe
- **Elements:** big record button with timer + waveform, "or upload audio" button, optional "+ add video" toggle (**available only from M2**; hidden in M1 builds, consistent with Flow A), language selector (defaults to preference), title field (optional), submit button.
- **Validation:** type/size/duration limits (FR-01); show friendly toast on violation.
- **Permissions:** microphone, storage; explain with playful dialog.

### S04 Processing
- **Elements:** animated bowl with stirring spoon, stage label, progress bar (`progress_pct`), "You can leave — we'll keep cooking" (back to Home allowed).
- **Failure:** error card with localized message from error `code`.

### S05 Review
- **Elements:** progress dots, uncertainty card (question, evidence play button, option chips, custom amount field with unit picker, **Skip**), "Done — see recipe" when none left.
- **Rule:** user can leave and return; open items persist (`status: needs_review`).

### S06 Recipe Detail
- **Header:** title, language chip, servings stepper (with an **"assumed"** badge and an *Edit baseline* link when `base_servings_assumed` is true), ⋯ menu (edit title, delete), **Start cooking** + **Ask Bowly** buttons.
- **Ingredients tab:** checklist rows (checkbox, name, quantity text, vague badge 🤏, edit pencil → quantity sheet); "uncertainty open" banner linking to S05 if any open.
- **Steps tab:** step cards (number, text, cue sticker *only if the step has a `cue`*, ▶ play segment, ingredient chips).
- **Original tab** (recorded recipes only): audio/video player, transcript (segments tappable), captions toggle. For `kind: "combined"` recipes this tab is replaced by **How we mixed it** (the `summary` and links to the two parent recipes).

### S07 Cook Mode
- Large step text, cue sticker, countdown-free (no timers in scope), previous/next, playback bar, captions, "Ask Bowly", checklist drawer, exit button.

### S08 Chat
- Message list, input bar with 📷 and 🎤-less text input (voice input is out of scope), quick replies, result cards (customise/substitution/photo), typing indicator "Bowly is stirring…".

### S09 Mix Two Recipes
- Two-slot picker, preferences field, result preview, editable ingredient list, save.

### S10 Settings
- Language selector, taste preferences (free text + sweetness/spice sliders + avoid list), "About Old Bowl" with tagline.

## 5. State machines

**Recipe status:** `processing` → (`needs_review` ⇄ `ready`) | `failed`. Resolving the last open uncertainty moves `needs_review → ready`.
**Job stage:** `queued → uploaded → denoising → transcribing → extracting → detecting_uncertainty → [verifying_video] → translating → finalising → done` (any stage may → `failed`).

## 6. Global UI states and behaviours

| Situation | Behaviour |
|---|---|
| No network | Banner "Bowly can't reach the kitchen. Check your connection." with Retry; recipes already loaded remain viewable. |
| Upload in progress | Progress ring on the submit button; cancel allowed. |
| Long processing (> 2 min) | Show reassurance copy and an option to go Home. |
| Hindi text missing | Show English + "translating…" chip and trigger translate; on failure or after 15 s keep English and show **Retry** instead of the chip. |
| API error | Map `error.code` → localized friendly message; always offer a next action. |
| Destructive actions (delete) | Confirm dialog in playful tone. |

## 7. Analytics-free event log (for QA/demo only)

Log to console (debug only): `upload_started`, `job_stage_changed`, `uncertainty_resolved`, `servings_changed`, `language_changed`, `chat_sent`, `photo_checked`, `cook_mode_opened`.
