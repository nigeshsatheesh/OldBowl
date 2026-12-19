---
name: "Old Bowl — Design System"
description: "Playful sticker-book & scrapbook UI design system for Old Bowl, pairing thick black outlines, hard offset shadows, flat bright fills, and rounded Baloo 2 / Nunito / Noto Sans Devanagari typography."
---

## Overview

Old Bowl ("Preserving Traditions, One Recipe at a Time") turns a grandmother's (dadi's) spoken cooking commentary into a recipe a first-time cook can follow, in English and Hindi. The visual language is a cheerful, cartoon-inspired sticker-book and scrapbook aesthetic—playful, colorful, friendly, and never corporate.

Every surface feels like a physical die-cut sticker or index card pinned to a warm kitchen notebook: 3px solid black outlines, crisp hard-offset black shadows with zero blur, flat bright fills, and hand-drawn cartoon illustrations starring **Bowly** (a round vintage steel bowl with a smiling face, orange cheeks, and a yellow spoon hat).

## Colors

The palette is strictly limited to seven core flat colors plus four 40%-opacity pastel card tints over white. **All text is pure Black (`#000000`)**—white text is never placed on any colored fill. Secondary text uses Black at 60% opacity (`text-black/60`), only on White, Sand, or pastel tints. No gradients, no glassmorphism, and at most 3 accent hues per screen.

- **Sunshine (`#FFDD00`)**: Primary actions, main buttons, current step highlights, and the Welcome screen background.
- **Lagoon (`#78C4C2`)**: Secondary buttons, selected chips, success states (paired with a check icon), and the Processing screen background.
- **Sand (`#FFF0BD`)**: Default app background across all standard screens.
- **Coral (`#F5800D`)**: Accent for special cards and error states (paired with a warning icon).
- **Sea (`#528CDA`)**: Accent for info highlights and video/mismatch cards (paired with an info icon).
- **Black (`#000000`)**: All text, 3px/2px outlines, and hard offset shadows.
- **White (`#FFFFFF`)**: Card surfaces and input fills.
- **Pastel Tints**: 40% palette color over white (`sunshine-tint`, `lagoon-tint`, `coral-tint`, `sea-tint`) for intro cards, status banners, and scrapbook stickers.

```yaml
colors:
  sunshine: "#FFDD00"
  lagoon: "#78C4C2"
  sand: "#FFF0BD"
  coral: "#F5800D"
  sea: "#528CDA"
  black: "#000000"
  white: "#FFFFFF"
  sunshine-tint: "#FFF199"
  lagoon-tint: "#C9E7E7"
  coral-tint: "#FBCC9E"
  sea-tint: "#BAD1F0"
  primary: "#FFDD00"
  on-primary: "#000000"
  secondary: "#78C4C2"
  on-secondary: "#000000"
  surface: "#FFF0BD"
  on-surface: "#000000"
  surface-card: "#FFFFFF"
  on-surface-card: "#000000"
  accent-coral: "#F5800D"
  on-accent-coral: "#000000"
  accent-sea: "#528CDA"
  on-accent-sea: "#000000"
  outline: "#000000"
```

## Typography

A warm, expressive three-font system hosted on Google Fonts:
- **Baloo 2** (bold, rounded) for headings, titles, numbers, quantities, and button labels.
- **Nunito** for English body text (16px) and supporting labels.
- **Noto Sans Devanagari** for Hindi body text and Devanagari labels.

```yaml
typography:
  display-lg:
    fontFamily: "Baloo 2"
    fontSize: 40px
    fontWeight: 800
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Baloo 2"
    fontSize: 32px
    fontWeight: 800
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Baloo 2"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Baloo 2"
    fontSize: 22px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: 0px
  title-md:
    fontFamily: "Baloo 2"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Nunito"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  hindi-body:
    fontFamily: "Noto Sans Devanagari"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Baloo 2"
    fontSize: 16px
    fontWeight: 700
    lineHeight: 20px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Nunito"
    fontSize: 13px
    fontWeight: 700
    lineHeight: 18px
    letterSpacing: 0px
```

## Layout & Spacing

Designed mobile-first for a `393x852` portrait viewport with generous breathing room. Screen horizontal padding is `20px`, with vertical rhythm steps of `8px`, `12px`, `16px`, and `24px`. All interactive touch targets (buttons, chips, nav items, language toggles) must be at least `48px` (`min-h-[48px]`).

```yaml
spacing:
  xs: 4px
  sm: 8px
  md: 12px
  lg: 16px
  screen-x: 20px
  xl: 24px
  2xl: 32px
  3xl: 48px
```

## Elevation & Depth

Depth is achieved purely through **sticker-book outlines and hard offset shadows**—never soft blur shadows, gradients, or glassmorphism:
- **Borders**: `3px solid #000000` on all cards, buttons, chips, and inputs (`2px solid #000000` on small badges).
- **Hard Offset Shadows**: `4px 4px 0px #000000` on cards; `3px 3px 0px #000000` on buttons and chips.
- **Playful Tilt**: Decorative stickers, badges, and select intro cards may tilt approximately `1.5deg` (`-rotate-[1.5deg]` or `rotate-[1.5deg]`); never tilt text-heavy content.

## Shapes

Every element uses friendly, rounded geometry:
- **Cards**: `20px` corner radius (`rounded-card`).
- **Inputs**: `16px` corner radius (`rounded-input`).
- **Buttons & Chips**: Fully rounded pills (`rounded-pill`).
- **Small Badges**: `12px` corner radius (`rounded-badge`).

```yaml
rounded:
  badge: 12px
  input: 16px
  card: 20px
  pill: 9999px
```

## Motion & Micro-interaction

Interactions feel snappy and tactile like pressing physical stickers or buttons:
- **Press State**: On active press, buttons and chips translate `2px` right and `2px` down while reducing their hard shadow to `1px 1px 0px #000000`.
- **No Decorative Loops**: Nothing loops or bounces continuously.

```yaml
motion:
  press:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 140ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone**: Warm, encouraging, and lightly humorous, sprinkled naturally with familiar Hindi words (*thoda sa*, *shabaash*, *namaste*).
- **No Gamification**: Never include points, badges, levels, XP, or streaks.
- **Bilingual Clarity**: English and Hindi are treated as first-class equals. Status indicators always pair an icon with text—never color alone (success = Lagoon + check, needs input = Sunshine + hand icon, error = Coral + warning icon, info = Sea tint + info icon).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
