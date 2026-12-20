import 'package:app/data/models/enums.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:app/features/review/review_screen.dart';
import 'package:app/features/recipe_detail/recipe_detail_screen.dart';
import 'package:app/main.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:app/widgets/pop_chip.dart';
import 'package:app/widgets/quantity_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'resolves sugar and nuts, skips cardamom, and opens the ready recipe',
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
      _goTo(tester, '/review/demo-gajar-halwa');
      await tester.pumpAndSettle();

      expect(find.byType(ReviewScreen), findsOneWidget);
      expect(
        find.text("Dadi said 'thoda sa' sugar. How much did she add?"),
        findsOneWidget,
      );
      expect(
        find.text('Playback is turned off for this demo recording.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('language-hi')));
      await tester.pump();
      expect(
        find.text('दादी ने \'थोड़ा सा\' चीनी कहा। उन्होंने कितनी डाली?'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('language-en')));
      await tester.pump();

      await tester.ensureVisible(find.text('½ cup'));
      await tester.tap(find.text('½ cup'));
      await tester.pump();
      expect(
        tester
            .widget<PopChip>(
              find.ancestor(
                of: find.text('½ cup'),
                matching: find.byType(PopChip),
              ),
            )
            .selected,
        isTrue,
      );
      expect(
        tester
            .widget<BowlyButton>(find.byKey(const ValueKey('review-save-next')))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const ValueKey('review-save-next')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Would you like to keep the nuts as a handful or specify an amount?',
        ),
        findsOneWidget,
      );

      _goTo(tester, '/home');
      await tester.pumpAndSettle();
      _goTo(tester, '/review/demo-gajar-halwa');
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Would you like to keep the nuts as a handful or specify an amount?',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '1');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('review-save-next')));
      await tester.pumpAndSettle();
      expect(find.text('How much cardamom should be added?'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('review-skip')));
      await tester.pumpAndSettle();
      expect(find.text('Done, see recipe'), findsOneWidget);

      await tester.tap(find.text('Done, see recipe'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.textContaining('½ cup'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('about ½ cup'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('1 handful'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 handful'), findsOneWidget);
      expect(
        tester
            .widget<QuantityText>(
              find.ancestor(
                of: find.text('1 handful'),
                matching: find.byType(QuantityText),
              ),
            )
            .value,
        1,
      );

      final updated = await repository.getRecipe('demo-gajar-halwa');
      expect(updated.status, RecipeStatus.ready);
      expect(
        updated.ingredients
            .firstWhere((ingredient) => ingredient.id == 'ing_sugar')
            .quantity
            .value,
        0.5,
      );
      expect(
        updated.ingredients
            .firstWhere((ingredient) => ingredient.id == 'ing_nuts')
            .quantity
            .value,
        1,
      );
      expect(
        updated.uncertainties
            .firstWhere((item) => item.id == 'unc_cardamom')
            .state,
        UncertaintyState.skipped,
      );
      expect(
        updated.ingredients
            .firstWhere((ingredient) => ingredient.id == 'ing_cardamom')
            .quantity
            .qualifier,
        Qualifier.missing,
      );
    },
  );
}

void _goTo(WidgetTester tester, String location) {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
}
