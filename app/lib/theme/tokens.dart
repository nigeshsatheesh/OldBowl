import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class OB {
  // Official palette
  static const sunshine = Color(0xFFFFDD00);
  static const lagoon = Color(0xFF78C4C2);
  static const sand = Color(0xFFFFF0BD);
  static const coral = Color(0xFFF5800D);
  static const sea = Color(0xFF528CDA);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);

  // Derived tints (palette colour @ 40% over white) — not new hues
  static const sunshineTint = Color(0xFFFFF199);
  static const lagoonTint = Color(0xFFC9E7E7);
  static const coralTint = Color(0xFFFBCC9E);
  static const seaTint = Color(0xFFBAD1F0);

  static const textSecondary = Color(0x99000000);

  // Shape
  static const radiusCard = 20.0;
  static const radiusInput = 16.0;
  static const radiusPill = 999.0;
  static const outline = 3.0;
  static const outlineSmall = 2.0;

  // Hard offset shadows
  static const cardShadowOffset = Offset(4, 4);
  static const buttonShadowOffset = Offset(3, 3);
  static const pressedTranslation = Offset(3, 3);
  static const cardShadow = BoxShadow(
    color: black,
    offset: cardShadowOffset,
    blurRadius: 0,
  );
  static const buttonShadow = BoxShadow(
    color: black,
    offset: buttonShadowOffset,
    blurRadius: 0,
  );
}

const obColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: OB.sunshine,
  onPrimary: OB.black,
  primaryContainer: OB.sunshineTint,
  onPrimaryContainer: OB.black,
  secondary: OB.lagoon,
  onSecondary: OB.black,
  secondaryContainer: OB.lagoonTint,
  onSecondaryContainer: OB.black,
  tertiary: OB.coral,
  onTertiary: OB.black,
  tertiaryContainer: OB.coralTint,
  onTertiaryContainer: OB.black,
  error: OB.coral,
  onError: OB.black,
  errorContainer: OB.coralTint,
  onErrorContainer: OB.black,
  surface: OB.white,
  onSurface: OB.black,
  onSurfaceVariant: OB.black,
  surfaceDim: OB.sand,
  surfaceBright: OB.white,
  surfaceContainerLowest: OB.white,
  surfaceContainerLow: OB.white,
  surfaceContainer: OB.white,
  surfaceContainerHigh: OB.white,
  surfaceContainerHighest: OB.white,
  outline: OB.black,
  outlineVariant: OB.black,
  shadow: OB.black,
  scrim: OB.black,
  inverseSurface: OB.black,
  onInverseSurface: OB.white,
  inversePrimary: OB.sunshine,
  surfaceTint: Colors.transparent,
);

ThemeData obTheme(Locale locale) {
  final baseTextTheme = ThemeData(brightness: Brightness.light).textTheme;
  final bodyTextTheme = locale.languageCode == 'hi'
      ? GoogleFonts.notoSansDevanagariTextTheme(baseTextTheme)
      : GoogleFonts.nunitoTextTheme(baseTextTheme);
  final displayTextTheme = GoogleFonts.baloo2TextTheme(baseTextTheme);
  final textTheme = bodyTextTheme
      .copyWith(
        displayLarge: displayTextTheme.displayLarge,
        displayMedium: displayTextTheme.displayMedium,
        displaySmall: displayTextTheme.displaySmall,
        headlineLarge: displayTextTheme.headlineLarge,
        headlineMedium: displayTextTheme.headlineMedium,
        headlineSmall: displayTextTheme.headlineSmall,
        titleLarge: displayTextTheme.titleLarge,
        titleMedium: displayTextTheme.titleMedium,
        titleSmall: displayTextTheme.titleSmall,
      )
      .apply(bodyColor: OB.black, displayColor: OB.black);

  return ThemeData(
    useMaterial3: true,
    colorScheme: obColorScheme,
    scaffoldBackgroundColor: OB.sand,
    fontFamily: locale.languageCode == 'hi'
        ? GoogleFonts.notoSansDevanagari().fontFamily
        : GoogleFonts.nunito().fontFamily,
    fontFamilyFallback: const ['Noto Sans Devanagari', 'Nunito', 'Baloo 2'],
    textTheme: textTheme,
  );
}
