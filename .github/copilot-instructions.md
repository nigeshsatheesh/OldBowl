# Old Bowl: Flutter frontend rules
- Specs are in project-documents/. Visual rules: uiux-brief.md (wins over Stitch).
  Behaviour/navigation: app-flow.md. API fields/enums: backend-schema.md.
- Flutter project is in app/. Design references are in .stitch/screens/.
- Use ONLY OB.* colour tokens from lib/theme/tokens.dart. No Colors.* except transparent.
  Never ColorScheme.fromSeed. Use the explicit obColorScheme from uiux-brief section 11.
- Text is always black. No gradients. 3px black outline, hard offset shadows (no blur),
  radii 20 / 16 / pill. Touch targets at least 48dp.
- Fonts: Baloo 2 (headings, numbers), Nunito (body), Noto Sans Devanagari (Hindi).
- Build only the 20 shared widgets from uiux-brief section 7. Screens compose them.
- State: Riverpod. Routing: go_router. HTTP: dio. UI text through ARB files (en, hi).
- Stitch HTML is a layout reference only. Never copy Tailwind classes.
- Null-safe Dart. No hard-coded secrets. Model names match backend-schema section 7.