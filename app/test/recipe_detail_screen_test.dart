import 'package:app/features/recipe_detail/recipe_detail_screen.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:app/main.dart';
import 'package:app/widgets/checklist_tile.dart';
import 'package:app/widgets/cue_sticker.dart';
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
      await _pumpUntilFound(tester, find.text('दादी का गाजर का हलवा'));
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

      await tester.scrollUntilVisible(
        find.text('कदम'),
        140,
        scrollable: _detailScrollable(),
      );
      await tester.tap(find.text('कदम'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('कद्दूकस की हुई गाजर डालकर भूनें।'),
        140,
        scrollable: _detailScrollable(),
      );
      expect(find.byType(CueSticker), findsOneWidget);
      expect(
        find.text('गाजर का रंग गहरा होने और कच्ची खुशबू जाने तक भूनते रहें।'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('दूध सूखने और घी किनारे छोड़ने तक पकाएँ।'),
        140,
        scrollable: _detailScrollable(),
      );
      expect(find.byType(CueSticker), findsNothing);

      await tester.scrollUntilVisible(
        find.text('मूल'),
        -140,
        scrollable: _detailScrollable(),
      );
      await tester.tap(find.text('मूल'));
      await tester.pump();
      expect(find.text('दादी की आवाज़'), findsOneWidget);
      expect(
        find.text('इस डेमो रिकॉर्डिंग का ऑडियो नहीं चल सकता।'),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      expect(find.text('सबसे पहले एक किलो गाजर कद्दूकस करें।'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('transcript-segment-seg_2')),
        140,
        scrollable: _detailScrollable(),
      );
      expect(
        tester
            .widget<InkWell>(
              find.byKey(const ValueKey('transcript-segment-seg_2')),
            )
            .onTap,
        isNotNull,
      );

      await tester.binding.setSurfaceSize(const Size(430, 900));
      await tester.pump();
      _goTo(tester, '/recipe/demo-combined');
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.text('परिवार की मिठाई का संगम'));
      await tester.scrollUntilVisible(
        find.text('हमने कैसे मिलाया'),
        140,
        scrollable: _detailScrollable(),
      );
      await tester.ensureVisible(find.text('हमने कैसे मिलाया'));
      await tester.tap(find.text('हमने कैसे मिलाया'));
      await tester.pump();
      await _pumpUntilFound(tester, find.text('नानी की चावल की खीर'));
      expect(
        find.text(
          'खीर से प्रेरित मलाईदार दूध का आधार, जिसमें हलवे के गाजर और इलायची के स्वाद हैं।',
        ),
        findsOneWidget,
      );
      expect(find.text('दादी का गाजर का हलवा'), findsOneWidget);
      expect(find.text('मूल'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('parent-recipe-ready-kheer')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('parent-recipe-ready-kheer')));
      await tester.pumpAndSettle();
      expect(find.text('नानी की चावल की खीर'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 20 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    finder,
    findsOneWidget,
    reason: find
        .byType(Text)
        .evaluate()
        .map((element) => (element.widget as Text).data)
        .join(' | '),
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
