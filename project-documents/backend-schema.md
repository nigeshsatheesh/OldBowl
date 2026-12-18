# Old Bowl — Backend Schema and API Contract

> **Doc set v1.2 · 18 Dec 2026 · Doc 3 of 7** — **Source of truth for API contracts, data models, field names, enums and endpoints.**
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> Any change here must be announced in the team channel and noted in §10 Changelog; all agents must re-read this file before touching models, endpoints or the Flutter data layer.
> Related: `technical-requirement.md` (stack), `project-requirement.md` (FR IDs), `app-flow.md` (screens consume these endpoints).

---

## 1. Conventions

- JSON, **snake_case**. IDs are strings (MongoDB `ObjectId` hex, exposed as `id`). Timestamps ISO-8601 UTC. Times inside media are **seconds (float)**.
- Header on every request: `X-Device-Id: <uuid>`. Missing → `400 DEVICE_ID_REQUIRED`.
- **All endpoint paths in this document (and in `app-flow.md`) are relative to the base path `/api/v1`.**
- **LocalizedText** = `{ "en": "string", "hi": "string | null" }`. English is canonical; Hindi is Devanagari.
- **Language codes:** `"en" | "hi"` (Transcribe codes `en-IN`, `hi-IN` are internal only).

## 2. Enums

| Enum | Values |
|---|---|
| `RecipeStatus` | `processing`, `needs_review`, `ready`, `failed` |
| `RecipeKind` | `recorded`, `combined` |
| `JobStatus` | `queued`, `running`, `succeeded`, `failed` |
| `JobStage` | `queued`, `uploaded`, `denoising`, `transcribing`, `extracting`, `detecting_uncertainty`, `verifying_video`, `translating`, `finalising`, `done` |
| `Unit` | `tsp`, `tbsp`, `cup`, `ml`, `l`, `g`, `kg`, `piece`, `pinch`, `handful`, `to_taste`, `other` |
| `Qualifier` | `exact`, `approx`, `vague`, `missing` |
| `QuantitySource` | `audio`, `video`, `user`, `agent_suggestion` |
| `CueType` | `visual`, `smell`, `sound`, `texture`, `time`, `other` |
| `Stage` (cooking) | `prep`, `heat`, `saute`, `add_liquid`, `simmer`, `reduce`, `season`, `finish`, `serve`, `other` |
| `UncertaintyType` | `missing_quantity`, `vague_quantity`, `unclear_step`, `inconsistency`, `audio_video_mismatch` |
| `UncertaintyState` | `open`, `resolved`, `skipped` |

## 3. MongoDB collections (database `oldbowl`)

### 3.1 `users`
```jsonc
{
  "_id": "<device_id uuid>",                 // anonymous; equals X-Device-Id
  "language": "en",                          // "en" | "hi"  (UI + recipe display)
  "preferences": {
    "taste_text": "I like butter chicken but not very sweet",  // free text, optional
    "sweetness": "low",                      // "low" | "medium" | "high" | null
    "spice": "medium",                       // "low" | "medium" | "high" | null
    "avoid": ["peanuts"]                     // free-text list
  },
  "created_at": "2026-12-18T05:00:00Z",
  "updated_at": "2026-12-18T05:00:00Z"
}
```
Index: `_id` only.

### 3.2 `recipes`
```jsonc
{
  "_id": "ObjectId",
  "device_id": "uuid",                       // owner
  "kind": "recorded",                        // RecipeKind
  "parent_recipe_ids": [],                   // set when kind == "combined"
  "status": "needs_review",                  // RecipeStatus
  "title": { "en": "Dadi's Gajar ka Halwa", "hi": "दादी का गाजर का हलवा" },
  "summary": null,                           // LocalizedText | null — for kind == "combined": how the two recipes were merged; null for recorded recipes
  "source_language": "hi",                   // language spoken / selected at upload
  "display_language": "hi",                  // default display language for this recipe
  "base_servings": 4,                        // int; if not spoken → 4 (no uncertainty raised); editable via PATCH
  "base_servings_assumed": true,             // true until the user edits base_servings; UI shows an "assumed" badge + Edit baseline
  "media": {
    "audio_s3_key": "devices/<id>/recipes/<rid>/raw/audio.m4a",
    "clean_audio_s3_key": "devices/<id>/recipes/<rid>/clean/audio.wav",
    "video_s3_key": null,                    // present only if video uploaded
    "duration_s": 164.2,
    "frames": [                              // filled in video flow (M2)
      { "t_s": 41.5, "s3_key": "devices/<id>/recipes/<rid>/frames/41_5.jpg",
        "stage": "saute", "observed_ingredients": ["grated carrot", "ghee"],
        "estimated_quantities": [ { "ingredient_id": "ing_2", "text": "about 2 tbsp ghee" } ] }
    ],
    "captions": { "en": "devices/.../captions/en.vtt", "hi": "devices/.../captions/hi.vtt" }
  },
  "transcript": {
    "language_code": "hi-IN",
    "text": "full transcript ...",
    "segments": [
      { "id": "seg_1", "start_s": 3.1, "end_s": 7.8, "text": "Sabse pehle ek kilo gajar kaddukas kar lo",
        "confidence": 0.91, "translations": { "en": "First, grate one kilo of carrots", "hi": null } }
    ]
  },
  "ingredients": [
    {
      "id": "ing_1",
      "name": { "en": "Carrots, grated", "hi": "गाजर, कद्दूकस की हुई" },
      "quantity": { "value": 1, "unit": "kg", "qualifier": "exact", "source": "audio" },
      "raw_phrase": "ek kilo gajar kaddukas kar lo",
      "note": { "en": null, "hi": null },
      "timestamp_s": 3.1,
      "optional": false,
      "uncertainty_ids": []
    },
    {
      "id": "ing_4",
      "name": { "en": "Sugar", "hi": "चीनी" },
      "quantity": { "value": null, "unit": "to_taste", "qualifier": "vague", "source": "audio",
                    "vague_text": "thoda sa" },
      "raw_phrase": "cheeni thoda sa daalo, chakh ke dekhna",
      "note": { "en": "Dadi said 'thoda sa' with a hand gesture — confirm amount", "hi": null },
      "timestamp_s": 92.4,
      "optional": false,
      "uncertainty_ids": ["unc_1"]
    }
  ],
  "steps": [
    {
      "id": "step_2", "order": 2,
      "text": { "en": "Add the grated carrots and sauté.", "hi": "गाजर डालकर भूनिए।" },
      "cue": { "en": "Keep sautéing until the carrots turn a deeper orange and the raw smell is gone — only then add the milk.",
               "hi": "गाजर का रंग गहरा होने और कच्ची खुशबू जाने तक भूनिए — तभी दूध डालिए।" },
      "cue_type": "visual",
      "stage": "saute",
      "start_s": 28.0, "end_s": 71.5,
      "ingredient_ids": ["ing_1", "ing_2"],
      "uncertainty_ids": []
    }
  ],
  "uncertainties": [
    {
      "id": "unc_1",
      "type": "vague_quantity",                // UncertaintyType
      "state": "open",                         // UncertaintyState
      "target": { "kind": "ingredient", "id": "ing_4" },   // kind: "ingredient" | "step"
      "question": { "en": "Dadi said 'thoda sa' sugar. How much did she add?", "hi": "दादी ने 'थोड़ा सा' चीनी कहा। उन्होंने कितनी डाली?" },
      "options": [
        { "id": "opt_1", "label": { "en": "½ cup", "hi": "½ कप" },  "value": { "value": 0.5, "unit": "cup" }, "source": "agent_suggestion" },
        { "id": "opt_2", "label": { "en": "¾ cup", "hi": "¾ कप" },  "value": { "value": 0.75, "unit": "cup" }, "source": "agent_suggestion" },
        { "id": "opt_3", "label": { "en": "Keep 'to taste'", "hi": "स्वादानुसार रखें" }, "value": { "value": null, "unit": "to_taste" }, "source": "user" }
      ],
      "evidence": { "segment_id": "seg_14", "timestamp_s": 92.4, "frame_t_s": null },
      "resolution": null                       // { "option_id": "opt_1" | null, "custom": {value, unit} | null, "resolved_at": "..." }
    }
  ],
  "user_overrides": [],                        // [{ "ingredient_id", "field": "quantity", "value": {...}, "at": "..." }]
  "created_at": "2026-12-18T09:00:00Z",
  "updated_at": "2026-12-18T09:02:10Z"
}
```
**Rules**
- `status` becomes `needs_review` when any uncertainty is `open`; `ready` when none are `open` (resolved or skipped).
- `quantity.qualifier = "vague" | "missing"` ⇒ `value` may be `null`; scaler never multiplies these.
- Every user-visible text field is a `LocalizedText`: `title`, `summary`, `ingredients[].name`, `ingredients[].note`, `steps[].text`, `steps[].cue`, `uncertainties[].question`, `options[].label`, `chat summary`.
- `steps[].start_s/end_s` and `ingredients[].timestamp_s` may be `null` only if the source gave none.
- Combined recipes (`kind: "combined"`) have no `media`/`transcript` (both `null`), `parent_recipe_ids` of length 2 and a non-null localized `summary`. The app hides the **Original** tab for them and shows **How we mixed it** (the `summary` + links to the parents) instead.

Indexes: `{device_id: 1, created_at: -1}`, `{device_id: 1, status: 1}`.

### 3.3 `jobs`
```jsonc
{
  "_id": "ObjectId", "device_id": "uuid", "recipe_id": "ObjectId",
  "status": "running",                       // JobStatus
  "stage": "transcribing",                   // JobStage
  "progress_pct": 35,                        // 0–100
  "has_video": false,
  "error": null,                             // { "code": "TRANSCRIBE_TIMEOUT", "message": "..." }
  "stage_log": [ { "stage": "denoising", "started_at": "...", "ended_at": "...", "duration_ms": 4210 } ],
  "created_at": "...", "updated_at": "...", "finished_at": null
}
```
Stage → progress mapping: `uploaded 5 · denoising 15 · transcribing 35 · extracting 55 · detecting_uncertainty 65 · verifying_video 75 · translating 88 · finalising 95 · done 100` (`verifying_video` skipped when no video).
Index: `{recipe_id: 1}`.

### 3.4 `recipe_progress`
```jsonc
{ "_id": "<device_id>:<recipe_id>", "device_id": "uuid", "recipe_id": "ObjectId",
  "servings": 4, "checked_ingredient_ids": ["ing_1"], "current_step_id": "step_2",
  "updated_at": "..." }
```

### 3.5 `chat_sessions`
```jsonc
{ "_id": "ObjectId", "device_id": "uuid", "recipe_id": "ObjectId", "language": "hi",
  "messages": [
    { "id": "msg_1", "role": "user", "text": "Is this too sweet?", "photo_s3_key": null, "at": "..." },
    { "id": "msg_2", "role": "assistant", "text": "...", "quick_replies": ["Reduce sugar"], "at": "..." }
  ],
  "created_at": "...", "updated_at": "..." }
```

## 4. S3 layout (bucket `S3_BUCKET`, private)

```
devices/{device_id}/recipes/{recipe_id}/
  raw/audio.{ext}            raw/video.{ext}
  clean/audio.wav
  frames/{t_s}.jpg           (t_s with '_' for '.', e.g. 41_5.jpg)
  captions/en.vtt  captions/hi.vtt
  chat/{session_id}/{n}.jpg  (dish photos)
devices/{device_id}/transcribe/{job_id}.json
```

## 5. REST API (`/api/v1`)

All responses `application/json` unless noted. `{id}` = recipe id.

### 5.1 Recipes and processing

| Method & path | Purpose | FR |
|---|---|---|
| `POST /recipes` | Multipart: `audio` (file, required unless `video`), `video` (file, optional; **M2 only** — M1 builds handle audio only, video is accepted from T-33), `language` (`en`\|`hi`), `title` (optional). Creates recipe + job, stores media in S3, starts pipeline. **202** → `{ "recipe_id", "job_id" }` | FR-01, 17 |
| `GET /jobs/{job_id}` | → `{ id, recipe_id, status, stage, progress_pct, error }` | NFR-02 |
| `POST /jobs/{job_id}/retry` | Re-run from the failed stage. 202. | NFR-06 |
| `GET /recipes` | List the device's recipes → `{ items: [RecipeSummary] }` where summary = `{ id, title, status, kind, display_language, ingredient_count, step_count, has_video, open_uncertainties, created_at }` | FR-12 |
| `GET /recipes/{id}` | Full `Recipe` (§3.2) | FR-12 |
| `PATCH /recipes/{id}` | Partial update of: `title`, `display_language`, `base_servings` (sets `base_servings_assumed: false`), and, per ingredient (by `id`), `quantity`, `name` and `note`. These are the **only** fields the "Apply" actions (customise, substitutions) may use. Edits are recorded in `user_overrides`; `quantity.source` becomes `user`. | FR-25, 24 |
| `DELETE /recipes/{id}` | Deletes recipe, progress, chat, S3 prefix. 204. | — |
| `PATCH /recipes/{id}/uncertainties/{uid}` | Body `{ "action": "resolve" \| "skip", "option_id": "opt_1" \| null, "custom": { "value": 0.5, "unit": "cup" } \| null }`. Applies the value to the target ingredient/step, sets state, recomputes recipe `status`. → updated `Recipe`. | FR-07 |
| `GET /recipes/{id}/progress` / `PUT /recipes/{id}/progress` | Checklist/serving state `{ servings, checked_ingredient_ids, current_step_id }` | FR-08 |
| `POST /recipes/{id}/scale` | Body `{ "servings": 8 }` → `{ servings, base_servings, base_servings_assumed, ingredients: [ { id, quantity, display_hint } ] }`. `display_hint`: `null` or `"adjust_to_taste"`. | FR-09 |
| `POST /recipes/{id}/translate` | Body `{ "target_language": "hi" }`; (re)generates missing translations. → `Recipe`. | FR-10, 11 |
| `GET /recipes/{id}/media-url?type=audio\|clean_audio\|video\|frame&key=` | → `{ url, expires_in }` presigned GET | FR-22 |
| `GET /recipes/{id}/captions?lang=en\|hi` | `text/vtt` | FR-20 |

### 5.2 Chat, taste, substitutions, combine

| Method & path | Purpose | FR |
|---|---|---|
| `POST /recipes/{id}/chat` | Multipart: `message` (text), `session_id` (optional), `photo` (optional image), `language`. → `ChatReply` | FR-13, 16 |
| `GET /recipes/{id}/chat/{session_id}` | Full message history | FR-13 |
| `POST /recipes/{id}/customise` | Body `{ "preferences_text": "less sweet", "servings": 4 }` (preferences default to the user's saved ones). → `CustomiseResult` | FR-14 |
| `POST /recipes/{id}/substitutions` | Body `{ "ingredient_id": "ing_3", "reason": "no khoya at home" }`. → `SubstitutionResult` | FR-15 |
| `POST /recipes/combine` | Body `{ "recipe_ids": ["a","b"], "preferences_text": "...", "language": "en" }` → new `Recipe` (`kind: "combined"`, status `ready`, localized `summary` of the merge, `media`/`transcript` = `null`) | FR-23 |

**ChatReply**
```jsonc
{ "session_id": "...", "message_id": "msg_2",
  "reply": { "en": "...", "hi": "..." },
  "quick_replies": [ { "en": "Reduce sugar", "hi": "चीनी कम करें" } ],
  "photo_feedback": {                        // null if no photo sent
    "on_track": true,                        // true | false | null (can't tell)
    "matched_step_id": "step_2",
    "observations": [ { "en": "Carrots look deep orange and glossy", "hi": "..." } ],
    "advice": { "en": "Ready for milk.", "hi": "..." } } }
```
**CustomiseResult**
```jsonc
{ "summary": { "en": "...", "hi": "..." },
  "changes": [ { "ingredient_id": "ing_4", "change": "reduce",   // reduce|increase|swap|add|remove
                 "from": { "value": 0.75, "unit": "cup" }, "to": { "value": 0.5, "unit": "cup" },
                 "reason": { "en": "You prefer less sweet", "hi": "..." } } ],
  "apply_hint": "PATCH /recipes/{id}" }      // client may apply via PATCH
```
**SubstitutionResult**
```jsonc
{ "ingredient_id": "ing_3",
  "options": [ { "name": { "en": "Milk powder + water", "hi": "..." },
                 "quantity": { "value": 0.5, "unit": "cup", "qualifier": "approx" },
                 "impact": { "en": "Slightly less rich", "hi": "..." } } ] }
```

**Applying a substitution or taste change:** the client calls `PATCH /recipes/{id}` with the affected ingredient's `name`, `quantity` and/or `note` (all supported PATCH fields). Example body:

```json
{ "ingredients": [ { "id": "ing_3",
    "quantity": { "value": 0.5, "unit": "cup", "qualifier": "approx" },
    "note": { "en": "Using milk powder instead of khoya", "hi": "खोया की जगह मिल्क पाउडर" } } ] }
```

**Combined recipe summary:** `Recipe.summary` is stored on the combined recipe when it is created and returned by every `GET /recipes/{id}`, e.g. `"summary": { "en": "Takes the carrot-sautéing method from Dadi's halwa and the milk base from Nani's kheer; sugar reduced to ½ cup.", "hi": "दादी के हलवे की गाजर भूनने की विधि और नानी की खीर का दूध वाला आधार लिया गया है; चीनी घटाकर ½ कप।" }`.

### 5.3 Preferences and health

| Method & path | Purpose |
|---|---|
| `GET /users/me` | `{ language, preferences }` (creates user lazily) |
| `PUT /users/me` | Update `language`, `preferences` |
| `GET /health` | `{ status: "ok" or "degraded", mongo: bool, s3: bool, bedrock: bool or null }` (`bedrock` is a cached check; `null` if not yet checked) |
| `GET /recipes/demo` | **Mock fixture** (golden-path `Recipe`, status `needs_review`) so FE is never blocked (T-06) |
| `GET /recipes/demo-combined` | **Mock fixture** of a `kind: "combined"` recipe (non-null `summary`, `media`/`transcript` = `null`) for building S06 "How we mixed it" and S09 (T-06) |

## 6. Error envelope

```json
{ "error": { "code": "TRANSCRIBE_TIMEOUT", "message": "Transcription took too long. Please retry.", "details": {} } }
```
Codes: `DEVICE_ID_REQUIRED`(400) · `VALIDATION_ERROR`(422) · `FILE_TOO_LARGE`(413) · `UNSUPPORTED_MEDIA`(415) · `NOT_FOUND`(404) · `TRANSCRIBE_FAILED` / `TRANSCRIBE_TIMEOUT` · `EXTRACTION_FAILED` · `MEDIA_PROCESSING_FAILED` · `AGENT_TIMEOUT` · `INTERNAL`(500). `message` is always user-presentable English; the app maps `code` to localized text.

## 7. Pydantic model names (backend `models/`) — must match Dart model names

`LocalizedText`, `Quantity`, `Ingredient`, `Step`, `UncertaintyOption`, `Uncertainty`, `TranscriptSegment`, `Transcript`, `Frame`, `Media`, `Recipe`, `RecipeSummary`, `Job`, `RecipeProgress`, `UserPreferences`, `User`, `ChatMessage`, `ChatReply`, `PhotoFeedback`, `CustomiseResult`, `SubstitutionResult`, `ScaleResult`.

## 8. Uncertainty resolution semantics

1. `resolve` + `option_id` → copy option `value` into the target (`ingredient.quantity` with `qualifier: "approx"` if from suggestion, `exact` if custom numeric, `source: "user"`), set `state: "resolved"`.
2. `resolve` + `custom` → same with the custom value.
3. `skip` → `state: "skipped"`; ingredient stays vague and displays `to taste`.
4. For `audio_video_mismatch`, options are `[audio value, video value, "my own"]`; chosen value becomes `source: "user"` and is **written into `ingredients[].quantity`** (the frame's `estimated_quantities` entry stays unchanged as evidence), so every later `GET /recipes/{id}` and `POST /recipes/{id}/scale` reflects the user's choice.
5. After each change recompute `status` (§3.2 rules) and `updated_at`.

## 9. Example: golden-path expected extraction (for fixtures)

`fixtures/expected_recipe.json` must contain at least: ingredients `carrots 1 kg exact`, `ghee 3 tbsp exact`, `milk 1 l exact`, `sugar vague` (+ `vague_quantity` uncertainty), `cardamom missing` (+ `missing_quantity`), `nuts handful vague` (+ `vague_quantity`); steps in order *grate → heat ghee → sauté carrots (cue: deeper colour, raw smell gone) → add milk, simmer → add sugar, cardamom → add nuts → finish (cue: milk absorbed, ghee leaves sides)*.

## 10. Changelog

| Date | Change | By |
|---|---|---|
| 17 Dec 2026 | v1.0 initial schema | — |
| 18 Dec 2026 | v1.2: mismatch resolution now explicitly written into `ingredients[].quantity` (§8.4); PATCH example for ingredient `note`/`quantity` and `summary` example added; `GET /recipes/demo-combined` mock added; authority-by-domain rule in header (`Recipe.summary` and ingredient `note` PATCH were already added in v1.1) | review |
| 18 Dec 2026 | v1.1: added `Recipe.summary` (combined recipes); PATCH now covers `base_servings` and ingredient `note`; `ScaleResult.base_servings_assumed`; `/health` includes `bedrock`; base-path note; `video` upload explicitly M2 | audit fixes |
