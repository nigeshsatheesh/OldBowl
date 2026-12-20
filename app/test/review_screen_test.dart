import 'package:app/data/models/enums.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:app/features/review/review_screen.dart';
import 'package:app/features/recipe_detail/recipe_detail_screen.dart';
import 'package:app/main.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:app/widgets/checklist_tile.dart';
import 'package:app/widgets/pop_chip.dart';
import 'package:app/widgets/quantity_text.dart';
import 'package:app/widgets/servings_stepper.dart';
import 'package:app/widgets/uncertainty_card.dart' as review_widgets;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'video mismatch resolves from video and scales in recipe detail',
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
      _goTo(tester, '/review/demo-video-mismatch');
      await tester.pumpAndSettle();

      final card = tester.widget<review_widgets.UncertaintyCard>(
        find.byType(review_widgets.UncertaintyCard),
      );
      expect(card.type, review_widgets.UncertaintyType.audioVideoMismatch);
      expect(find.text('Video mismatch'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(
        find.text(
          'Dadi said 3 tbsp butter, but the video looks like about 2 tbsp. Which one?',
        ),
        findsOneWidget,
      );
      expect(find.text('Audio: 3 tbsp'), findsOneWidget);
      expect(find.text('Video: ~2 tbsp'), findsOneWidget);
      expect(find.text('My own'), findsOneWidget);
      expect(find.text('Video frame unavailable'), findsOneWidget);
      expect(find.text('0:48'), findsOneWidget);
      expect(find.byType(ChecklistTile), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('language-hi')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'दादी ने 3 बड़ा चम्मच मक्खन कहा, पर वीडियो में लगभग 2 बड़ा चम्मच दिख रहे हैं। कौन सा रखें?',
        ),
        findsOneWidget,
      );
      expect(find.text('वीडियो: लगभग 2 बड़ा चम्मच'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('language-en')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Video: ~2 tbsp'));
      await tester.tap(find.text('Video: ~2 tbsp'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('review-save-next')));
      await tester.pumpAndSettle();
      expect(find.text('Done, see recipe'), findsOneWidget);

      final resolved = await repository.getRecipe('demo-video-mismatch');
      final butter = resolved.ingredients.single;
      expect(butter.quantity.value, 2);
      expect(butter.quantity.qualifier, Qualifier.approx);
      expect(butter.quantity.source, QuantitySource.user);

      await tester.tap(find.text('Done, see recipe'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('butter'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byType(ChecklistTile));
      expect(find.text('butter'), findsOneWidget);
      expect(find.text('about 2 tbsp'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ServingsStepper),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('about 2½ tbsp'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final customRepository = MockRecipeRepository();
      await customRepository.getRecipe('demo-video-mismatch');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recipeRepositoryProvider.overrideWithValue(customRepository),
          ],
          child: const MyApp(),
        ),
      );
      _goTo(tester, '/review/demo-video-mismatch');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(review_widgets.UncertaintyCard), findsOneWidget);

      expect(find.byType(TextField), findsNothing);
      await tester.ensureVisible(find.text('My own'));
      await tester.tap(find.text('My own'));
      await tester.pump();
      expect(
        tester
            .widget<review_widgets.UncertaintyCard>(
              find.byType(review_widgets.UncertaintyCard),
            )
            .customChoiceSelected,
        isTrue,
      );
      await tester.ensureVisible(find.byType(TextField));
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), '1.5');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('review-save-next')));
      await tester.pumpAndSettle();

      final customResolved = await customRepository.getRecipe(
        'demo-video-mismatch',
      );
      expect(customResolved.ingredients.single.quantity.value, 1.5);
      expect(customResolved.ingredients.single.quantity.unit, Unit.tbsp);
      expect(
        customResolved.ingredients.single.quantity.source,
        QuantitySource.user,
      );
      expect(tester.takeException(), isNull);
    },
  );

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
