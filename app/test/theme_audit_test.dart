import 'dart:io';

import 'package:app/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every ColorScheme color role uses an OB token', () {
    const obTokens = <Color>[
      OB.sunshine,
      OB.lagoon,
      OB.sand,
      OB.coral,
      OB.sea,
      OB.black,
      OB.white,
      OB.sunshineTint,
      OB.lagoonTint,
      OB.coralTint,
      OB.seaTint,
      OB.textSecondary,
    ];

    final roles = <String, Color>{
      'primary': obColorScheme.primary,
      'onPrimary': obColorScheme.onPrimary,
      'primaryContainer': obColorScheme.primaryContainer,
      'onPrimaryContainer': obColorScheme.onPrimaryContainer,
      'secondary': obColorScheme.secondary,
      'onSecondary': obColorScheme.onSecondary,
      'secondaryContainer': obColorScheme.secondaryContainer,
      'onSecondaryContainer': obColorScheme.onSecondaryContainer,
      'tertiary': obColorScheme.tertiary,
      'onTertiary': obColorScheme.onTertiary,
      'tertiaryContainer': obColorScheme.tertiaryContainer,
      'onTertiaryContainer': obColorScheme.onTertiaryContainer,
      'error': obColorScheme.error,
      'onError': obColorScheme.onError,
      'errorContainer': obColorScheme.errorContainer,
      'onErrorContainer': obColorScheme.onErrorContainer,
      'surface': obColorScheme.surface,
      'onSurface': obColorScheme.onSurface,
      'onSurfaceVariant': obColorScheme.onSurfaceVariant,
      'surfaceDim': obColorScheme.surfaceDim,
      'surfaceBright': obColorScheme.surfaceBright,
      'surfaceContainerLowest': obColorScheme.surfaceContainerLowest,
      'surfaceContainerLow': obColorScheme.surfaceContainerLow,
      'surfaceContainer': obColorScheme.surfaceContainer,
      'surfaceContainerHigh': obColorScheme.surfaceContainerHigh,
      'surfaceContainerHighest': obColorScheme.surfaceContainerHighest,
      'outline': obColorScheme.outline,
      'outlineVariant': obColorScheme.outlineVariant,
      'shadow': obColorScheme.shadow,
      'scrim': obColorScheme.scrim,
      'inverseSurface': obColorScheme.inverseSurface,
      'onInverseSurface': obColorScheme.onInverseSurface,
      'inversePrimary': obColorScheme.inversePrimary,
    };

    for (final role in roles.entries) {
      expect(
        obTokens,
        contains(role.value),
        reason: 'ColorScheme role ${role.key} is not an OB token.',
      );
    }
    expect(obColorScheme.surfaceTint, Colors.transparent);

    final themeSource = File('lib/theme/tokens.dart').readAsStringSync();
    expect(themeSource, isNot(contains('ColorScheme.fromSeed')));
  });
}
