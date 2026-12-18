# Old Bowl — Project Requirement

> **Doc set v1.2 · 18 Dec 2026 · Doc 1 of 7** · Build window: **Fri 18 – Sun 20 Dec 2026 (IST)**
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> **Companion docs:** `technical-requirement.md`, `backend-schema.md`, `app-flow.md`, `uiux-brief.md`, `implementation-plan.md`, `team-roles-and-milestones.md`.
> **ID conventions used across all docs:** `F1–F7` features · `FR-xx` functional requirements · `NFR-xx` non-functional · `S01–S10` screens · `T-xx` tasks · `M1/M2` milestones · roles `FE`, `BE`, `AI`, `MP`.

---

## 1. Product summary

**Name:** Old Bowl  **Tagline:** *Preserving Traditions, One Recipe at a Time.*

Old Bowl turns a recording of a grandmother (dadi) cooking — her running, half-gestured, Hinglish commentary — into a structured recipe that a first-time cook can follow. It keeps the **cues that matter** (e.g. "the carrots should turn deeper orange and lose their raw smell before the milk goes in") and **never invents** what dadi didn't clearly say. When she says *"thoda sa"* with a gesture the microphone can't capture, the app asks the user to confirm the amount instead of guessing.

## 2. Problem and the hard part

| | |
|---|---|
| Problem | Family recipes live in voices and hands, not in measurements. Transcripts of cooking commentary are messy, vague and out of order. |
| Hard part | Aligning **what is said** with **what is done**, especially vague quantities ("thoda sa", "ek mutthi") paired with gestures audio cannot capture. |
| Our answer | (1) Clean audio → transcript with timestamps. (2) An AI agent extracts ingredients/steps/**cues**. (3) An **uncertainty layer** flags vague/missing/conflicting info and asks the user. (4) Optional video frames are used to cross-check ingredients and amounts and flag mismatches. |

**Design principle — "Ask, don't invent."** Any quantity or instruction not clearly present in the source is marked as an *uncertainty*, never silently filled in.

## 3. Users and personas

| Persona | Need |
|---|---|
| **Aarav, 21, first-time cook** | Follow dadi's halwa without prior knowledge; wants clear amounts, visual cues, substitutes. |
| **Meera, 35, family archivist** | Record dadi once, keep the original audio/video plus a clean written recipe in Hindi/English. |
| **Dadi, 70s (source, not an app user)** | Cooks naturally; never has to dictate "properly". |

## 4. Goals and non-goals

**Goals (3-day hackathon):**
1. Golden path works end-to-end: upload dadi audio → clean → transcribe → structured recipe → resolve uncertainties → cook with checklist and serving scaler, in **English and Hindi**.
2. Cook-time help: chatbot, substitutions, taste-based tweaks, dish-photo check.
3. Optional video: frame analysis, audio-vs-video mismatch alerts, timestamp-linked cooking guidance.
4. A playful, colorful, demo-ready Flutter app.

**Non-goals (explicitly out of scope):** user accounts/login (anonymous device ID only), payments, social sharing/feeds, languages beyond English and Hindi, offline mode, live (real-time) streaming transcription, nutrition calculation, iOS release (Android build + web/desktop preview is enough).

## 5. Feature scope and priority

Priority: **M**ust / **S**hould / **C**ould. Milestone: see `team-roles-and-milestones.md`.

| ID | Feature | Priority | Milestone |
|---|---|---|---|
| F1 | Audio-based recipe conversion (upload/record, noise reduction, STT, structured extraction, cues) | **M** | **M1** |
| F1u | Uncertainty detection and user clarification (cross-cutting, core to the brief) | **M** | **M1** |
| F6 | Ingredient checklist + serving-size calculator | **M** | **M1** |
| F7 | Language preference: English / Hindi (UI, recipe, captions) | **M** | **M1** (UI + recipe) / **M2** (captions) |
| F2 | Interactive AI cooking chatbot (Q&A, taste tweaks, substitutions, dish-photo check) | **M** (photo check **S**) | **M2** |
| F4 | Audio + video analysis (video upload, audio extraction, frame verification, mismatch alert, captions) | **S** | **M2** (video upload and verification ship together; M1 is audio-only) |
| F5 | Video/time-based process assistance (Cook Mode synced to timestamps) | **S** | **M2** |
| F3 | Creative recipe combination ("Grandma's Recipes") | **C** (optional per brief) | **M2** (first to be cut) |

## 6. Functional requirements

| FR | Feat. | Pri. | Requirement | Acceptance criteria |
|---|---|---|---|---|
| FR-01 | F1 | M | User can **record in-app or upload** an audio file (mp3, m4a, wav, aac, ogg; ≤ 25 MB; ≤ 10 min). | File lands in S3; a `recipe` + `job` are created and the Processing screen opens. |
| FR-02 | F1 | M | Audio is **noise-reduced** (FFmpeg + RNNoise) and normalised before STT. | Clean file (16 kHz mono WAV) stored; original retained untouched. |
| FR-03 | F1 | M | Audio is transcribed with **timestamps** via Amazon Transcribe (English/Hindi/Hinglish). | `transcript.segments[]` with `start_s`, `end_s`, `text`, `confidence`. |
| FR-04 | F1 | M | Agent extracts **ingredients** (name, quantity, unit, raw phrase), and **steps** (ordered, with timestamps). | Golden-path recipe yields ≥ 90 % of ingredients and all main steps. |
| FR-05 | F1 | M | Agent captures **cues** (visual/smell/sound/texture checkpoints) attached to the step they belong to. | Golden path: step before "add milk" carries the carrot-colour cue. |
| FR-06 | F1u | M | System flags **missing, vague, conflicting or unclear** info as `uncertainties`; it never fabricates values. | "thoda sa" → `quantity.qualifier = "vague"` + an open uncertainty. |
| FR-07 | F1u | M | **Review screen** lets the user resolve each uncertainty (pick option, type custom value, or skip). | Resolved items update the recipe; all resolved/skipped → status `ready`. |
| FR-08 | F6 | M | **Ingredient checklist**: tick/untick ingredients; state persists per device and recipe. | Reopen recipe → ticks preserved. |
| FR-09 | F6 | M | **Serving-size calculator** rescales quantities (e.g. 2 → 4 servings). Vague quantities are *not* multiplied; they show "adjust to taste". The baseline serving size is editable. | 2→4 doubles exact quantities; fractions display nicely (½, ¼). If the baseline was not spoken, an **"assumed"** badge is shown and the user can edit it (`base_servings` via PATCH). |
| FR-10 | F7 | M | The language is selected on S01 and can be switched instantly on every subsequent screen (S02–S10); UI strings, ingredients, steps and cues display in that language. | Choosing a language on S01 sets it; the toggle on any of S02–S10 updates the screen without reprocessing. |
| FR-11 | F7 | M | Recipe content is translated (EN canonical ↔ HI) during processing. | Every user-visible text has `en` and `hi`. |
| FR-12 | F1 | M | Recipes are **saved, listed and re-opened**; original media retained in S3. | Home shows saved recipes; detail loads from MongoDB. |
| FR-13 | F2 | M | **Chatbot** answers questions about the open recipe, in the selected language. | "Why add milk later?" answered using recipe context and cues. |
| FR-14 | F2 | M | **Taste preferences** (e.g. "less sweet") produce personalised suggestions with **alternative measurements**. | Response lists ingredient-level changes with from/to quantities and reasons. |
| FR-15 | F2 | M | **Substitutions** suggested when an ingredient is unavailable. | Each option includes ratio/quantity and expected impact. |
| FR-16 | F2 | S | **Dish-photo check**: user uploads a photo; AI compares it with the expected stage/cue and advises. | Returns `on_track`, observations and advice tied to a step. |
| FR-17 | F4 | S | **(M2)** User may upload a **cooking video**; audio is extracted and processed as in FR-02/03. The video option appears in the app only from M2. | Video stored in S3; recipe created from its audio. |
| FR-18 | F4 | S | **Frame analysis** identifies visible ingredients/stages from selected frames. | `media.frames[]` with observed ingredients and stage label. |
| FR-19 | F4 | S | **Audio-vs-video mismatch** is flagged (e.g. audio 3 tbsp, video ≈ 2 tbsp) and user chooses the value. | Uncertainty type `audio_video_mismatch` with options for audio / video / custom. |
| FR-20 | F4 | S | **Captions** generated from transcript segments (EN/HI) and shown over audio/video playback. | WebVTT available per language. |
| FR-21 | F5 | S | **Stage detection**: steps carry `start_s`/`end_s` and a `stage` label. | Each step has a timestamp range. |
| FR-22 | F5 | S | **Cook Mode** highlights the relevant step and cue as playback time advances; tapping a step seeks playback. | Works for audio-only (cleaned audio) and video. |
| FR-23 | F3 | C | **Combine two recipes** into a new one with an AI-suggested merge. | New recipe `kind: "combined"` with `parent_recipe_ids` and a localized `summary` explaining the merge; no Original tab is shown for it. |
| FR-24 | F3 | C | User can **customise ingredients/measurements** of the combined recipe. | Edits persisted via recipe PATCH. |
| FR-25 | F1 | M | User can **edit** recipe title, baseline servings, and ingredient names, quantities and notes manually. | PATCH persists; edit marked `source: "user"`. |

## 7. Non-functional requirements (summary — details in `technical-requirement.md`)

| NFR | Requirement |
|---|---|
| NFR-01 | A 3-minute audio is processed to a reviewable recipe in **≤ 90 s** (p50) on the demo setup. |
| NFR-02 | UI stays responsive; every async step shows progress (stage-aware Processing screen). |
| NFR-03 | All AI output is schema-validated (Pydantic); invalid output is retried once, then surfaces as an uncertainty/error, never as bad data. |
| NFR-04 | No AWS credentials or secrets in the app; media accessed via short-lived presigned URLs. |
| NFR-05 | English + Hindi (Devanagari) render correctly everywhere. |
| NFR-06 | Graceful failure: any pipeline failure sets `status: "failed"` with a human-readable message and a retry option. |

## 8. Assumptions and constraints

- Team of **4**, three days (**18, 19, 20 Dec 2026**), two milestones (M1 on 19 Dec, M2 on 20 Dec).
- Final submission **time on 20 Dec is not stated**; plan assumes **code freeze 11:00 IST** and **submission-ready by 14:00 IST** on 20 Dec. Adjust if the real cut-off is earlier.
- AWS account with Transcribe, Bedrock (model access enabled for the chosen multimodal model) and S3 is available to the team on Day 1.
- MongoDB Atlas free tier cluster is available.
- If the recording does not say how many people the recipe serves, the app assumes **4**, shows an **"assumed"** badge and lets the user edit the baseline. No uncertainty is raised for this, so the demo count in §11 stays at three.
- No auth: users are identified by an anonymous `X-Device-Id` header generated by the app.

## 9. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Transcribe handles Hinglish code-switching poorly | Bad extraction | Day-1 spike (T-09); allow language hint `en-IN`/`hi-IN`; cheap fallback = user selects language; keep raw phrases. |
| Bedrock model access not enabled / quota | Blocks AI work | Verify on Day 1 morning (T-11); model ID is an env var; keep a second model ID ready. |
| Video analysis too slow/expensive | M2 slip | Sample ≤ 8 frames; run async after recipe is reviewable; F4/F5 are **Should**. |
| Scope too large for 3 days | Missed demo | Cut order: F3 → FR-16 → FR-20/FR-22 polish → FR-19. F1, F1u, F6, F7, F2 chat are protected. |
| RNNoise removes soft speech | Worse transcript | Make denoise a toggle; compare transcript confidence with/without (T-09). |

## 10. Golden path (used for demo and all testing)

**Dish:** Gajar ka halwa by dadi. **Input:** ~2–3 min Hinglish audio (and optionally a video of the same cooking).

Reference commentary (the team records this, or similar, in T-09). Intentional edge cases are marked ⚠:

> "Sabse pehle ek kilo gajar kaddukas kar lo. Kadhai mein teen chammach ghee garam karo. Gajar daalo aur bhuno… jab tak gajar ka rang thoda gehra ho jaye aur kachchi khushboo chali jaye — tab doodh daalna. ⚠ *(cue before milk)* Ab ek litre doodh daalo aur dheemi aanch pe pakne do. ⚠ Cheeni **thoda sa** daalo, *(vague + gesture)* chakh ke dekhna. Elaichi kootkar daal do. Aakhir mein **ek mutthi** kaju-badam. ⚠ *(vague)* Jab doodh sookh jaye aur ghee kinare chhodne lage, halwa tayyar hai."

Expected results: ingredients = carrots 1 kg, ghee 3 tbsp, milk 1 L, sugar *(vague → uncertainty)*, cardamom *(missing qty → uncertainty)*, nuts *(handful, vague)*; steps with cues: *carrots deeper in colour and raw smell gone → add milk*; *milk absorbed and ghee leaving the sides → done*.

## 11. Definition of success for the demo

1. Upload golden-path audio → recipe appears with correct ingredients and the carrot cue.
2. **Three** uncertainties are detected (sugar — vague, cardamom — missing, nuts — vague); the user **resolves two (sugar, nuts) and skips one (cardamom)**, which then shows as "to taste".
3. Servings changed 4 → 8 (baseline 4 shown as "assumed"), checklist ticked, language toggled to Hindi.
4. Chatbot suggests a less-sweet version and a substitute for khoya/ghee.
5. (M2) Video mismatch alert and Cook Mode following the video; optional recipe combination.

## 12. Glossary

| Term | Meaning |
|---|---|
| Cue | Sensory checkpoint (colour, smell, sound, texture) that tells the cook a step is done. |
| Uncertainty | A flagged gap/conflict the system will not guess; resolved by the user. |
| Vague quantity | Non-numeric amount ("thoda sa", "ek mutthi", "andaaze se"). |
| Canonical language | English text stored as `en`; Hindi stored beside it as `hi`. |
| Golden path | The single scripted scenario used for testing and demo. |
