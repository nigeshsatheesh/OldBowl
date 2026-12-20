import 'package:app/data/recipe_repository.dart';
import 'package:app/features/cook_mode/cook_mode_screen.dart';
import 'package:app/l10n/generated/app_localizations.dart';
import 'package:app/state/locale_provider.dart';
import 'package:app/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('mock playback follows timestamps and fits Hindi at 1.3x', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = MockRecipeRepository();

    await tester.pumpWidget(_testApp(repository));
    await tester.pumpAndSettle();

    expect(find.text('डेमो प्लेबैक'), findsOneWidget);
    expect(find.text('गाजर धोकर, छीलकर कद्दूकस करें।'), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.play_arrow_rounded));
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('भारी कड़ाही में घी गरम करें।'), findsOneWidget);
    expect(
      (await repository.getProgress('demo-gajar-halwa')).currentStepId,
      'step_heat_ghee',
    );

    await tester.tap(find.byKey(const ValueKey('cook-ingredients-handle')));
    await tester.pumpAndSettle();

    expect(find.text('घी'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('checklist-toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final progress = await repository.getProgress('demo-gajar-halwa');
    expect(progress.checkedIngredientIds, contains('ing_ghee'));
    expect(progress.currentStepId, 'step_heat_ghee');
    expect(tester.takeException(), isNull);
  });
}

Widget _testApp(MockRecipeRepository repository) {
  final container = ProviderContainer(
    overrides: [recipeRepositoryProvider.overrideWithValue(repository)],
  );
  container.read(localeProvider.notifier).setLanguage('hi');
  addTearDown(container.dispose);
  return UncontrolledProviderScope(
    container: container,
    child: Consumer(
      builder: (context, ref, _) {
        final locale = ref.watch(localeProvider);
        return MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: obTheme(locale),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: const CookModeScreen(recipeId: 'demo-gajar-halwa'),
            ),
          ),
        );
      },
    ),
  );
}
