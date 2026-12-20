import 'package:app/data/models/models.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:app/features/settings/settings_screen.dart';
import 'package:app/main.dart';
import 'package:app/theme/tokens.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:app/widgets/pop_chip.dart';
import 'package:app/widgets/sticker_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mock user preferences survive repository recreation', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = MockRecipeRepository();
    await repository.putUser(
      const User(
        language: 'hi',
        preferences: UserPreferences(
          tasteText: 'Less sweet',
          sweetness: 'low',
          spice: 'medium',
          avoid: ['peanuts'],
        ),
      ),
    );

    final restored = await MockRecipeRepository().getUser();

    expect(restored.language, 'hi');
    expect(restored.preferences.tasteText, 'Less sweet');
    expect(restored.preferences.sweetness, 'low');
    expect(restored.preferences.spice, 'medium');
    expect(restored.preferences.avoid, ['peanuts']);
  });

  testWidgets('S10 fits Hindi on a small screen and saves language changes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );
    SharedPreferences.setMockInitialValues({});

    final repository = MockRecipeRepository();
    await repository.putUser(
      const User(
        language: 'hi',
        preferences: UserPreferences(
          tasteText: 'कम मीठा',
          sweetness: 'low',
          spice: 'high',
          avoid: ['मूँगफली'],
        ),
      ),
    );
    final container = ProviderContainer(
      overrides: [recipeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('सेटिंग्स'), findsNWidgets(2));
    expect(find.text('आपकी रसोई, आपके नियम'), findsOneWidget);
    expect(find.text('स्वाद की पसंद'), findsOneWidget);
    expect(find.text('खाना पकाने की शैली का नोट'), findsOneWidget);
    expect(find.text('मसाले का स्तर'), findsOneWidget);
    expect(find.text('इन सामग्रियों से बचें'), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));
    expect(find.text('ओल्ड बाउल के बारे में'), findsOneWidget);
    for (final key in [
      'settings-language-card',
      'settings-taste-card',
      'settings-about-card',
    ]) {
      expect(
        tester.widget<StickerCard>(find.byKey(ValueKey(key))).backgroundColor,
        OB.white,
      );
    }
    expect(
      tester
          .widget<BowlyButton>(
            find.byKey(const ValueKey('settings-language-hi')),
          )
          .variant,
      BowlyButtonVariant.primary,
    );
    final avoidTag = tester.widget<PopChip>(
      find.ancestor(of: find.text('मूँगफली ×'), matching: find.byType(PopChip)),
    );
    expect(avoidTag.selectedColor, OB.lagoonTint);
    expect(avoidTag.showSelectedIcon, isFalse);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('settings-language-en')));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsNWidgets(2));
    expect((await repository.getUser()).language, 'en');

    final avoidField = find.descendant(
      of: find.byKey(const ValueKey('settings-avoid-input')),
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(avoidField);
    await tester.enterText(avoidField, 'almonds');
    final addButton = find.widgetWithText(BowlyButton, 'Add');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect((await repository.getUser()).preferences.avoid, contains('almonds'));
    expect(
      (await MockRecipeRepository().getUser()).preferences.avoid,
      contains('almonds'),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
