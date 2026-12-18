# Old Bowl — UI/UX Brief

> **Doc set v1.2 · 18 Dec 2026 · Doc 5 of 7** — **Single source of truth for all visual design.** Other documents (notably `implementation-plan` T-15/T-16/T-48) follow this file; they must not invent visual decisions of their own.
> **Authority by domain (source of truth):** **Backend Schema** → API contracts, data models, field names, enums · **Technical Requirement** → architecture and technologies · **Project Requirement** → product scope and functional requirements · **App Flow** → navigation, screens and user interactions · **UI/UX Brief** → all visual design (colours, typography, components, illustrations) — it has final authority over visual decisions even where App Flow describes a screen · **Implementation Plan** → tasks, dependencies, acceptance criteria · **Team Roles & Milestones** → ownership and milestones. If two documents conflict on something outside their own domain, the owning document wins; if the domain is unclear, ask in the team channel.
> Screen IDs `S01–S10` come from `app-flow.md`. Functionality, navigation and flows are **unchanged** by this redesign; only visual presentation changes.

---

## 1. Design intent

**Feeling:** a cheerful, cartoon-inspired **sticker-book / scrapbook** cooking app. Bold hand-drawn food illustrations, thick black outlines, rounded shapes, sticker-like cards with hard offset shadows, and bright colours used consistently. It should feel fun and approachable — not a formal recipe-management tool.

**Keywords:** playful · colorful · cartoon · sticker-like · bold outlines · friendly · bilingual · forgiving.

**Personality of the app voice ("Bowly", the old steel bowl mascot):** cheerful, curious, never bossy; short sentences; gentle humour; sprinkles of Hindi words (*thoda sa*, *shabaash*) even in English mode; **honest about uncertainty** ("I couldn't catch that — help me out?").

**Priority order when in conflict:** usability and readability > consistency > decoration.

## 2. Colour system (official Old Bowl palette)

Use **exactly** these seven HEX values as the **only base colours**. The derived tints and the Black @ 60 % text token listed below the table are the only permitted variants — no arbitrary additional hues. The previous (v1.0) palette is **retired**: none of its colours, names or tokens may remain in code, assets or documents.

| Token | Name | Hex | Role |
|---|---|---|---|
| `sunshine` | Sunshine | `#FFDD00` | **Primary** — main buttons, key highlights, current step |
| `lagoon` | Lagoon | `#78C4C2` | **Secondary** — secondary buttons, selected elements, success |
| `sand` | Sand | `#FFF0BD` | **Background** — default app background |
| `coral` | Coral | `#F5800D` | **Accent** — special feature cards, decorative accents, errors (with ⚠ icon) |
| `sea` | Sea | `#528CDA` | **Accent** — informational highlights, secondary feature cards, video/mismatch |
| `black` | Black | `#000000` | Text, outlines, shadows |
| `white` | White | `#FFFFFF` | Card surfaces |

**Derived tints** (for pastel card surfaces; these are the palette colours blended 40 % over white, **not new hues**): `sunshineTint #FFF199` · `lagoonTint #C9E7E7` · `coralTint #FBCC9E` · `seaTint #BAD1F0`. Secondary text = Black at 60 % opacity, **allowed only on White, Sand and the four tints** (measured 5.5 / 5.3 / 5.1 / 4.9 : 1 on the Sunshine / Lagoon / Coral / Sea tints; ≥ 4.5 : 1 required). On Sunshine, Lagoon, Coral and Sea fills always use full Black. Disabled labels use Black @ 60 % on White/Sand only.

### 2.1 Usage

| UI element | Colour |
|---|---|
| Main application background | Sand |
| Card surfaces | White (or a derived tint for highlighted cards) |
| Primary buttons | Sunshine |
| Secondary buttons / selected chips | Lagoon |
| Highlighted cards | Sunshine / Lagoon (tints) |
| Special feature cards (Mix recipes, Cook Mode, mismatch) | Coral / Sea (tints) |
| Borders, outlines, hard shadows | Black |
| Main text | Black |
| Secondary text | Black @ 60 % |

**Semantic states using only palette colours (always paired with an icon + text, never colour alone):** success / ready → Lagoon + ✓ · needs your input / warning → Sunshine + ✋ · error → Coral + ⚠ · info / video mismatch → Sea + ⓘ. These are realised with the existing components only: `BowlyToast` / `BowlyDialog` for transient feedback and Sunshine-tint or Sea-tint `StickerCard` banners (or `UncertaintyCard`) for persistent warning/info — no extra components.

### 2.2 Rules

1. **Default background is Sand.** Only two screens use a flat full-bleed palette colour: **S01 Welcome = Sunshine** and **S04 Processing = Lagoon**. No other background overrides.
2. Use Sand and White as the base; Sunshine, Lagoon, Coral and Sea are **accents** — do not use all colours equally on every screen (max three distinct accent hues, tints included, visible at once on a screen; illustrations are excluded from the count — the screen descriptions in §8 are written to comply).
3. **All text is Black** (on White, Sand, tints and palette fills). Never put white text on Sunshine, Lagoon, Coral or Sea — contrast would fail WCAG AA (e.g. white on Sea ≈ 3.4 : 1).
4. Avoid gradients, glassmorphism and corporate-looking cards. Flat fills only.
5. Light theme only for the hackathon.

## 3. Typography

| Role | Font | Weight / size |
|---|---|---|
| Display / headings | **Baloo 2** (rounded, friendly; supports Latin + Devanagari) | 700–800, 28–36 sp |
| Titles | Baloo 2 | 600–700, 20–24 sp |
| Body | **Nunito** (Latin) / **Noto Sans Devanagari** (Hindi body) | 400–600, 16 sp |
| Quantities / numbers | Baloo 2 | 700 (chunky) |
| Cook Mode step text | Baloo 2 | 600, 26–30 sp |

Clear hierarchy (one display size per screen, titles for card headers, body for content). Hindi text gets **+10 % line height**; never use ALL CAPS in Hindi. Avoid formal/serif/corporate typography. Fonts via `google_fonts` with bundled fallbacks so English and Hindi both render.

## 4. Shape, spacing, elevation

- **Outline:** 3 px Black on cards, buttons, chips, inputs and illustrations' containers (2 px on small chips/badges). Scale slightly with screen density.
- **Hard offset shadow:** Black, **no blur**; cards `Offset(4, 4)`, buttons/chips `Offset(3, 3)`. Pressed state: shadow collapses to 0 and the widget translates by the same offset.
- **Corner radius:** 20 (cards), 999 (buttons, chips), 16 (inputs).
- **Tilt:** selected decorative stickers (cue stickers, badges, some recipe cards) may rotate ±1.5° — static, set once per widget; never tilt text-heavy content such as step text in Cook Mode or chat bubbles.
- **Spacing scale:** 4 · 8 · 12 · 16 · 24 · 32; screen padding 20; **spacious layouts** with clearly separated sections.
- Touch targets ≥ 48 × 48 dp.

## 5. Motion

| Moment | Animation |
|---|---|
| Buttons | Press-down into the shadow (translate + shadow collapse, 120 ms) with a small squash-and-stretch release |
| Cards appear | Staggered pop-in (scale 0.92→1, 250 ms, 60 ms stagger) |
| Processing (S04) | Cartoon cooking scene (Bowly stirring a kadhai, carrots tossing) as Lottie or looped sprite; stage label slides; colourful progress bar fills |
| Checklist tick | Bouncy checkmark + tiny sparkle; row text strikes through softly |
| Uncertainty resolved (S05) | Card slides off with a whoosh; its progress dot flips from *pending* to *completed* |
| Recipe ready | Short confetti burst in palette colours + Bowly cheering (feedback only — **no points, badges, levels or streaks**) |
| Servings change | Rolling number (AnimatedSwitcher) |
| Mascot idle | Subtle blink/wobble every ~4 s |

Respect the system "reduce motion" setting: disable confetti, Bowly's idle blink/wobble and all decorative animation; replace pop-ins and press squash with simple fades or instant changes; set the static sticker tilt (§4) to 0°.

## 6. Mascot and illustration

**Illustration style (one style everywhere):** hand-drawn **cartoon** look — **thick black outlines (≈3 px at 1×), flat bright fills from the palette, simple rounded shapes, friendly expressions**, minimal shading (a single flat highlight stripe at most). Simple visual storytelling (e.g. a pot boiling over for errors, an empty bowl for empty states).

**Bowly (mascot):** a round old steel bowl with a smiling face, Coral cheeks, a Sunshine spoon "hat", body in Lagoon/white. Expressions: `happy`, `listening` (ear cupped), `thinking` (spoon on chin), `cheering`, `oops` (sweat drop), `sleepy` (empty state).

**Illustration set to produce (T-48; original artwork only):**
- *Ingredients & tools (~12):* carrot, ghee jar, milk glass, sugar bowl, cardamom pods, mixed nuts, kadhai, spoon/karchi, grater, recipe scroll, microphone, camera.
- *Scenes (4):* empty bowl (S02 empty state), processing/cooking scene (S04), success/ready (S05→S06), pot-boiled-over (errors).
- *S01 hero:* large cartoon cooking illustration with Bowly and dadi-style kitchen props (no real people required).

**Delivery priority (T-48):** (1) Bowly + expressions, the S02 empty-state illustration and the S04 processing illustration — needed for M1; (2) the remaining food/tool illustrations, other scenes and the S01 hero — by M2. Temporary emoji or simple placeholders are acceptable for non-essential illustrations until the core pipeline works.

**Restrictions:** do **not** copy the taco or any content from the reference images; create Old Bowl's own cooking illustrations. Emoji are acceptable only as temporary stand-ins during development. Keep decoration light — usability beats ornament.

## 7. Component library (canonical definition — implemented in T-16)

This table is the **exact** component list. `implementation-plan` T-16 builds every component below; screen tasks (T-19, T-20, T-21, T-36, T-37) only compose these widgets with data. Names must be identical in both documents.

All components use the tokens in §11, a 3 px Black outline, hard shadow, and support English and Hindi text without clipping. Each component implements **only the states that are meaningful for its purpose** — e.g. `BowlyButton`: default / pressed / disabled; `PopChip`: default / selected / disabled; `ChecklistTile`: default / completed; `StageProgress` dots: pending / current / completed; `BowlyToast` / `BowlyDialog`: success / warning / error / info; `CueSticker`, `BowlyProgress`: no interactive states. Do not create artificial states just to fill the widget gallery. Where a state exists it is distinguishable by icon/text as well as colour; interactive targets are ≥ 48 dp.

| Component | Notes |
|---|---|
| `BowlyButton` | Large rounded pill. Variants: `primary` (Sunshine), `secondary` (Lagoon), `accent` (Coral), `ghost` (White). Bold Black label. Press animation per §5. States: default / pressed / disabled (disabled = White fill with a Black @ 60 % label — the approved secondary-text exception, only on White/Sand). |
| `StickerCard` | White (or tint) surface, 3 px outline, hard shadow, optional tilt. |
| `RecipeCard` | `StickerCard` with illustration/emoji thumbnail, title (selected language), status badge, rotating tint cycling through **Sunshine / Lagoon / Coral tints only** (Sea tint is reserved for informational and video surfaces). |
| `PopChip` | Selectable chip (unselected White, selected Lagoon, outlined). Used for options, quick replies, filters. |
| `BowlyInput` | Rounded 16 radius, 3 px outline, **White fill** on the Sand background; focus = Sunshine hard-shadow offset; error = Coral outline + ⚠ + helper text. |
| `BowlyProgress` | Thick rounded bar with 3 px outline; Sunshine fill by default. Generic progress (e.g. upload). |
| `StageProgress` | Pipeline/review progress. Variant `bar` (S04): sliding stage label + `BowlyProgress` driven by `progress_pct`. Variant `dots` (S05): "n of m sorted" dots with states **pending** (outlined) / **current** (Sunshine) / **completed** (Lagoon + ✓). |
| `BowlyNavBar` | 3 items (My Bowl, **Add** centre large Sunshine button, Settings), outlined bar on Sand. |
| `CueSticker` | Tilted sticker with icon by `cue_type` (👀 visual, 👃 smell, 👂 sound, ✋ texture, ⏱ time) and cue text. **Displayed whenever the step has a `cue`** — never fabricated for steps without one (preserves the no-invention rule). |
| `VagueBadge` | 🤏 pill "adjust to taste" in Sunshine tint. |
| `AssumedBadge` | Small pill "assumed" next to the servings baseline when `base_servings_assumed` is true, with *Edit baseline* link. |
| `QuantityText` | Formats fractions (½ ¼ ¾ ⅓), unit in the selected language, handles vague/missing. |
| `ServingsStepper` | −/+ round buttons with rolling number. |
| `LangToggle` | Two-segment pill `EN | हि`; present in the top bar of S02–S10 (S01 uses two big language-choice buttons instead). |
| `EmptyState` | Illustration + headline + CTA. |
| `BowlyDialog` / `BowlyToast` | Rounded, outlined, with hard shadow. Four variants: success = Lagoon + ✓, warning = Sunshine + ✋, error = Coral + ⚠, info = Sea tint + ⓘ. |
| `ChecklistTile` | Checkbox + name + quantity + pencil; bounce on tick; checked = Lagoon fill. |
| `UncertaintyCard` | Large White card: question, evidence row with ▶, option chips, custom input, Skip. |
| `ChatBubble` | User: Sunshine tint; Bowly: Lagoon tint with mascot avatar. Straight (untilted). |

## 8. Screen-level direction (S01–S10)

Same layout language on every screen — do not create a different design language per screen.

| Screen | Visual direction |
|---|---|
| **S01 Welcome** | Flat **Sunshine** background; large cartoon cooking illustration with Bowly; colourful introduction cards (Lagoon / Coral tints); two big language buttons; bold **Next** button (functionality unchanged: language choice → S02). |
| **S02 Home** | Sand background; playful tilted `RecipeCard`s cycling through the three recipe tints (Sunshine / Lagoon / Coral); colourful feature sections (e.g. "Mix recipes" Coral-tint card once ≥ 2 ready recipes); illustrated empty state; prominent **Add Recipe** (large Sunshine centre nav button). Greeting "Namaste! What's cooking today?". |
| **S03 Add** | Large illustrated **record button** (Coral, outlined, pulsing while recording) with a playful waveform (bars alternating Sunshine and Lagoon, black outlined — so S03 shows only Coral, Sunshine and Lagoon); upload cards in White with a Lagoon-tint highlight (audio now; video card appears from M2). |
| **S04 Processing** | Flat **Lagoon** background; cartoon cooking animation; colourful `StageProgress` (bar variant); illustrated stage labels (cleaning → listening → reading → spotting → translating → plating). |
| **S05 Review** | Sand background; **large White uncertainty cards** with bold outlines; colourful answer `PopChip`s; `StageProgress` dots (pending/current/completed); mismatch variant uses Sea tint with the frame thumbnail. |
| **S06 Detail** | Header tinted with one of the four official derived tints (chosen per recipe); pill segmented tabs; colourful ingredient and instruction cards; **cue stickers only where a cue exists**; prominent serving controls (+ `AssumedBadge`); **Original** tab for recorded recipes, **How we mixed it** for combined recipes. |
| **S07 Cook Mode** | Highest readability: large Black instruction text; **current step in a Sunshine card**; cue sticker; cooking illustrations kept small and out of the text area; minimal chrome. |
| **S08 Chat** | Friendly chatbot with Bowly avatar; colourful message bubbles (Sunshine / Lagoon tints); illustrated result cards (changes = Sunshine tint, substitutions = Lagoon tint, photo check = Sea tint). |
| **S09 Mix** | Two illustrated recipe cards merging into one colourful result card (Coral/Sea tints); merge `summary` shown on the result; editable ingredient list. |
| **S10 Settings** | Setting tiles (White with Sunshine/Lagoon highlights), rounded controls, playful preference sliders with illustrated ends (🍬 sweetness, 🌶️ spice — replace with illustrations when available). |

## 9. Microcopy (EN / HI) — tone samples

| Context | English | हिन्दी |
|---|---|---|
| Home greeting | "Namaste! What's cooking today?" | "नमस्ते! आज क्या पक रहा है?" |
| Empty state | "Your bowl is empty. Let's add dadi's first recipe!" | "आपका कटोरा खाली है। चलिए दादी की पहली रेसिपी जोड़ें!" |
| Processing stages | "Cleaning the kitchen noise…" · "Listening to dadi…" · "Spotting the 'thoda sa's…" | "रसोई का शोर साफ़ हो रहा है…" · "दादी को सुन रहे हैं…" · "'थोड़ा सा' ढूँढ रहे हैं…" |
| Uncertainty prompt | "Dadi said 'thoda sa'. How much was it?" | "दादी ने 'थोड़ा सा' कहा। कितना था?" |
| Vague badge | "Adjust to taste" | "स्वादानुसार" |
| Assumed servings | "Dadi didn't say how many this serves — we assumed 4. Change it?" | "दादी ने नहीं बताया कि कितने लोगों के लिए है — हमने 4 माना है। बदलें?" |
| Mismatch | "Dadi said 3 tbsp, but the video looks like about 2. Which one?" | "दादी ने 3 चम्मच कहा, पर वीडियो में लगभग 2 दिख रहे हैं। कौन सा रखें?" |
| Ready | "Shabaash! Your recipe is ready." | "शाबाश! आपकी रेसिपी तैयार है।" |
| Error | "Oops! The pot boiled over. Try again?" | "अरे! बर्तन उफन गया। फिर कोशिश करें?" |
| Chat typing | "Bowly is stirring…" | "बाउली हिला रही है…" |

All UI strings live in `app/lib/l10n/app_en.arb` and `app_hi.arb`. Copy review owner: **MP** (T-48).

## 10. UX principles specific to Old Bowl

1. **Cues are first-class.** When a step has a cue, its sticker is visible on the step without scrolling or tapping. Steps without a cue show no sticker.
2. **Ask, don't invent.** Uncertainty cards are friendly, not alarming; vague quantities are shown honestly with the 🤏 badge; assumed servings show the "assumed" badge.
3. **Hear dadi.** Wherever the app shows an extracted fact, offer ▶ to hear the original moment (`evidence.timestamp_s`).
4. **One thing at a time** in Review and Cook Mode (large type, minimal choices).
5. **Instant bilingual.** The language toggle is available on every screen from S02 to S10 and never loses state.
6. **Forgiving.** Everything editable, skippable, retryable.
7. **No feature creep from the visual style:** no levels, badges, points, streaks or other gamification; no new functionality.

## 11. Accessibility and Flutter implementation notes

- Contrast AA with Black text on all fills (see §2.2 rule 3); dynamic type up to 1.3×; `Semantics` labels on icon buttons, checklist tiles and mascot (decorative → `excludeFromSemantics`).
- Colour is never the only indicator (badges and states always have icon + text).
- Haptic feedback (light) on tick/resolve.
- **Responsive check:** layouts are verified on a small phone (≈ 360 × 640 dp) and a standard phone (≈ 393 × 852 dp), with Hindi text and system text scale 1.3×, with no overflow or clipped content.
- **Theme tokens** (`lib/theme/tokens.dart`):

```dart
import 'package:flutter/material.dart';

class OB {
  // Official palette
  static const sunshine = Color(0xFFFFDD00);
  static const lagoon   = Color(0xFF78C4C2);
  static const sand     = Color(0xFFFFF0BD);
  static const coral    = Color(0xFFF5800D);
  static const sea      = Color(0xFF528CDA);
  static const black    = Color(0xFF000000);
  static const white    = Color(0xFFFFFFFF);

  // Derived tints (palette colour @ 40% over white) — not new hues
  static const sunshineTint = Color(0xFFFFF199);
  static const lagoonTint   = Color(0xFFC9E7E7);
  static const coralTint    = Color(0xFFFBCC9E);
  static const seaTint      = Color(0xFFBAD1F0);

  static const textSecondary = Color(0x99000000); // Black @ 60%

  // Shape
  static const radiusCard = 20.0, radiusInput = 16.0;
  static const outline = 3.0, outlineSmall = 2.0;
  static const cardShadow = [BoxShadow(color: black, offset: Offset(4, 4), blurRadius: 0)];
  static const chipShadow = [BoxShadow(color: black, offset: Offset(3, 3), blurRadius: 0)];
}
```
- **Material 3 colour roles — do not use `ColorScheme.fromSeed`** (it generates colours outside the palette). Build the scheme explicitly so every role resolves to an `OB.*` token, with `surfaceTint` transparent (use the role names available in the project's Flutter version):

```dart
const obColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: OB.sunshine,   onPrimary: OB.black,
  primaryContainer: OB.sunshineTint,   onPrimaryContainer: OB.black,
  secondary: OB.lagoon,   onSecondary: OB.black,
  secondaryContainer: OB.lagoonTint,   onSecondaryContainer: OB.black,
  tertiary: OB.coral,     onTertiary: OB.black,
  tertiaryContainer: OB.coralTint,     onTertiaryContainer: OB.black,
  error: OB.coral,        onError: OB.black,
  errorContainer: OB.coralTint,        onErrorContainer: OB.black,
  surface: OB.white,      onSurface: OB.black,
  onSurfaceVariant: OB.black,
  surfaceDim: OB.sand, surfaceBright: OB.white,
  surfaceContainerLowest: OB.white, surfaceContainerLow: OB.white,
  surfaceContainer: OB.white, surfaceContainerHigh: OB.white, surfaceContainerHighest: OB.white,
  outline: OB.black, outlineVariant: OB.black,
  shadow: OB.black, scrim: OB.black,
  inverseSurface: OB.black, onInverseSurface: OB.white, inversePrimary: OB.sunshine,
  surfaceTint: Colors.transparent,
);
```
- `ThemeData(useMaterial3: true, colorScheme: obColorScheme, scaffoldBackgroundColor: OB.sand)`; then override text theme (Baloo 2 / Nunito / Noto Sans Devanagari) and component themes (buttons, chips, inputs, dialogs, nav bar, progress) to match §4 and §7. **Rule:** widgets use `OB.*` tokens only — no `Colors.*` except `Colors.transparent`, and no reliance on Material defaults that derive colours. T-16 includes a small theme-audit test asserting every `ColorScheme` role maps to an `OB.*` token.
- Assets: `assets/images/bowly_{happy,listening,thinking,cheering,oops,sleepy}.svg|png`, `assets/images/illus_*.svg|png` (set in §6), `assets/lottie/processing.json`.

## 12. Deliverables and ownership

| Item | Owner | Task |
|---|---|---|
| Theme + tokens + fonts + l10n | FE | T-15 |
| Component library (exactly §7) | FE | T-16 |
| Illustration pack (Bowly, food/utensil set, scenes, processing Lottie) | MP | T-48 |
| Hindi/English copy review | MP | T-48 |
| Final polish pass (empty/error states, motion, Hindi layout, responsive check) | FE | T-40 |
| Integrating illustration assets into screens and verifying rendering | FE | T-19, T-40 (assets delivered by MP, T-48) |

## 13. Changelog

| Date | Change |
|---|---|
| 17 Dec 2026 | v1.0 initial design brief (superseded) |
| 18 Dec 2026 | v1.1 new official palette (Sunshine/Lagoon/Sand/Coral/Sea/Black/White); sticker-cartoon illustration style; revised components (§7), screen direction (§8), tokens (§11); background rule fixed (Sand default, S01/S04 flat exceptions); `CueSticker` only when a cue exists; assumed-servings badge and copy |
| 18 Dec 2026 (rev 2) | Component list made canonical for T-16 (added `StageProgress`; `ChecklistTile`, `UncertaintyCard`, `ChatBubble` now built in T-16); all retired-palette names removed from the document |
| 18 Dec 2026 | v1.2: base-colour vs derived-tint rule clarified; secondary-text contrast rule (Black @ 60 % only on White/Sand/tints); component states only where meaningful; illustration delivery priority (T-48); responsive check (small + standard phone, Hindi, 1.3× text); FE integrates assets |
| 18 Dec 2026 | v1.2 (audit fixes): tint contrast values recorded; disabled-label rule aligned with the 60 % Black exception; BowlyInput fill = White; warning/info mapped to existing components; ≤ 3 accent hues enforced on S01, S02, S03, S10 (RecipeCard tints = Sunshine/Lagoon/Coral); S06 header tint restricted; explicit `ColorScheme` (no `fromSeed`) + theme-audit test; reduced-motion behaviour clarified |
