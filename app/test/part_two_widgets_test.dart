import 'package:app/l10n/generated/app_localizations.dart';
import 'package:app/theme/tokens.dart';
import 'package:app/widgets/assumed_badge.dart';
import 'package:app/widgets/checklist_tile.dart';
import 'package:app/widgets/cue_sticker.dart';
import 'package:app/widgets/empty_state.dart';
import 'package:app/widgets/quantity_text.dart';
import 'package:app/widgets/recipe_card.dart';
import 'package:app/widgets/servings_stepper.dart';
import 'package:app/widgets/sticker_card.dart';
import 'package:app/widgets/vague_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('QuantityText formats fractions and vague quantities by locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        const Column(
          children: [
            QuantityText(
              value: 0.5,
              unit: QuantityUnit.cup,
              qualifier: QuantityQualifier.exact,
            ),
            QuantityText(
              value: 0.75,
              unit: QuantityUnit.tbsp,
              qualifier: QuantityQualifier.approx,
            ),
            QuantityText(
              value: null,
              unit: QuantityUnit.toTaste,
              qualifier: QuantityQualifier.missing,
            ),
          ],
        ),
      ),
    );

    expect(find.text('½ कप'), findsOneWidget);
    expect(find.text('लगभग ¾ बड़ा चम्मच'), findsOneWidget);
    expect(find.text('स्वादानुसार'), findsOneWidget);
  });

  testWidgets(
    'CueSticker is absent without cue and localizes an existing cue',
    (tester) async {
      await tester.pumpWidget(
        _localizedApp(
          const Column(
            children: [
              CueSticker(cue: null),
              CueSticker(
                cue: {'en': 'Look for a deeper colour', 'hi': 'गहरा रंग देखें'},
                cueType: CueType.visual,
              ),
            ],
          ),
        ),
      );

      expect(find.text('गहरा रंग देखें'), findsOneWidget);
      expect(find.text('👀'), findsOneWidget);
      expect(find.byType(StickerCard), findsOneWidget);
    },
  );

  testWidgets('RecipeCard localizes the title and uses only recipe tints', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        const RecipeCard(
          title: {'en': 'Carrot halwa', 'hi': 'गाजर का हलवा'},
          status: RecipeStatus.needsReview,
          thumbnail: Text('🥕'),
          tintIndex: 2,
        ),
      ),
    );

    expect(find.text('गाजर का हलवा'), findsOneWidget);
    expect(find.text('आपकी मदद चाहिए'), findsOneWidget);
    final card = tester.widget<StickerCard>(find.byType(StickerCard));
    expect(card.backgroundColor, OB.coralTint);
    expect(
      RecipeStatus.fromWireValue('needs_review'),
      RecipeStatus.needsReview,
    );
  });

  testWidgets('ServingsStepper increments and does not decrement below one', (
    tester,
  ) async {
    var servings = 1;
    await tester.pumpWidget(
      _localizedApp(
        StatefulBuilder(
          builder: (context, setState) => ServingsStepper(
            servings: servings,
            onChanged: (value) => setState(() => servings = value),
          ),
        ),
        locale: const Locale('en'),
      ),
    );

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Decrease servings'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Decrease servings'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('Badges, checklist completion, and empty-state CTA work', (
    tester,
  ) async {
    var completed = false;
    var edited = false;
    var actioned = false;
    await tester.pumpWidget(
      _localizedApp(
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              const VagueBadge(),
              AssumedBadge(onEditBaseline: () => edited = true),
              ChecklistTile(
                name: 'गाजर',
                quantity: const QuantityText(
                  value: 1,
                  unit: QuantityUnit.kg,
                  qualifier: QuantityQualifier.exact,
                ),
                completed: completed,
                onCompletedChanged: (value) =>
                    setState(() => completed = value),
                onEdit: () => edited = true,
              ),
              EmptyState(
                illustration: const Text('🥣'),
                headline: 'कटोरा खाली है',
                actionLabel: 'रेसिपी जोड़ें',
                onAction: () => actioned = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('स्वादानुसार'), findsOneWidget);
    await tester.tap(find.text('आधार बदलें'));
    expect(edited, isTrue);

    await tester.tap(
      find
          .descendant(
            of: find.byType(ChecklistTile),
            matching: find.byType(InkWell),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 320));
    expect(completed, isTrue);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('रेसिपी जोड़ें'));
    expect(actioned, isTrue);
  });
}

Widget _localizedApp(Widget child, {Locale locale = const Locale('hi')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: obTheme(locale),
    home: Scaffold(
      body: SingleChildScrollView(child: Center(child: child)),
    ),
  );
}
