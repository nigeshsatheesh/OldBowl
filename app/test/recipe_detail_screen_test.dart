import 'package:app/features/recipe_detail/recipe_detail_screen.dart';
import 'package:app/main.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:app/widgets/checklist_tile.dart';
import 'package:app/widgets/quantity_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'renders Hindi detail at small size and restores checklist progress',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );

      final repository = MockRecipeRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [recipeRepositoryProvider.overrideWithValue(repository)],
          child: const MyApp(),
        ),
      );
      _goTo(tester, '/recipe/demo-gajar-halwa');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const ValueKey('language-hi')));
      await tester.pumpAndSettle();

      expect(find.byType(RecipeDetailScreen), findsOneWidget);
      expect(find.text('दादी का गाजर का हलवा'), findsOneWidget);
      await tester.tap(find.byTooltip('लोगों की संख्या बढ़ाएँ'));
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('सामग्री'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('सामग्री'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('3 चीज़ों में आपकी मदद चाहिए'),
        160,
        scrollable: _detailScrollable(),
      );
      expect(find.text('3 चीज़ों में आपकी मदद चाहिए'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('गाजर, कद्दूकस की हुई'),
        160,
        scrollable: _detailScrollable(),
      );
      expect(
        tester.widget<QuantityText>(find.byType(QuantityText).first).value,
        1.25,
      );
      final carrotRow = find.ancestor(
        of: find.text('गाजर, कद्दूकस की हुई'),
        matching: find.byType(ChecklistTile),
      );
      final checkbox = find.descendant(
        of: carrotRow,
        matching: find.byKey(const ValueKey('checklist-toggle')),
      );
      await tester.tap(checkbox);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(tester.widget<ChecklistTile>(carrotRow).completed, isTrue);
      expect(
        (await repository.getProgress('demo-gajar-halwa')).checkedIngredientIds,
        contains('ing_carrots'),
      );

      _goTo(tester, '/home');
      await tester.pumpAndSettle();
      _goTo(tester, '/recipe/demo-gajar-halwa');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('गाजर, कद्दूकस की हुई'),
        160,
        scrollable: _detailScrollable(),
      );

      expect(
        tester
            .widget<ChecklistTile>(
              find.ancestor(
                of: find.text('गाजर, कद्दूकस की हुई'),
                matching: find.byType(ChecklistTile),
              ),
            )
            .completed,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

void _goTo(WidgetTester tester, String location) {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
}

Finder _detailScrollable() => find
    .descendant(
      of: find.byType(RecipeDetailScreen),
      matching: find.byType(Scrollable),
    )
    .first;
