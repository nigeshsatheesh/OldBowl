import 'package:app/data/recipe_repository.dart';
import 'package:app/features/add_recipe/add_recipe_screen.dart';
import 'package:app/features/processing/processing_screen.dart';
import 'package:app/main.dart';
import 'package:app/state/locale_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('S03 and S04 fit Hindi at 360x640 with 1.3x text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    var now = DateTime.utc(2026, 1, 1);
    final repository = MockRecipeRepository(now: () => now);
    final created = await repository.createRecipe(
      audioPath: 'dadi.m4a',
      language: 'hi',
    );
    final jobId = created['job_id']! as String;
    final container = ProviderContainer(
      overrides: [recipeRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).setLanguage('hi');

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pump(const Duration(milliseconds: 350));
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/add');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(AddRecipeScreen), findsOneWidget);
    expect(find.text('दादी की रेसिपी जोड़ें'), findsOneWidget);
    expect(find.text('हिन्दी'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    now = now.add(const Duration(seconds: 3));
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/processing/$jobId');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ProcessingScreen), findsOneWidget);
    expect(find.text('दादी की बात सुन रहे हैं'), findsWidgets);
    expect(find.text('Watching the video…'), findsNothing);
    expect(tester.takeException(), isNull);

    now = now.add(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('दादी ने थोड़ा सा कहा…'), findsOneWidget);
  });
}
