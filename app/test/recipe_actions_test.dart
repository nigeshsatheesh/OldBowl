import 'package:app/data/recipe_repository.dart';
import 'package:app/main.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('S06 cooking and chat actions are enabled and navigate', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        recipeRepositoryProvider.overrideWithValue(MockRecipeRepository()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/recipe/demo-gajar-halwa');
    await tester.pumpAndSettle();

    final startCooking = find.widgetWithText(BowlyButton, 'Start cooking');
    await _pumpUntilFound(tester, startCooking);
    await tester.ensureVisible(startCooking);
    expect(tester.widget<BowlyButton>(startCooking).onPressed, isNotNull);
    await tester.tap(startCooking);
    await tester.pumpAndSettle();
    expect(find.text('Cook mode'), findsOneWidget);

    GoRouter.of(tester.element(find.byType(Scaffold).first)).pop();
    await tester.pumpAndSettle();
    final askBowly = find.widgetWithText(BowlyButton, 'Ask Bowly');
    await _pumpUntilFound(tester, askBowly);
    await tester.ensureVisible(askBowly);
    expect(tester.widget<BowlyButton>(askBowly).onPressed, isNotNull);
    await tester.tap(askBowly);
    await tester.pumpAndSettle();
    expect(find.text('Ask Bowly'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 20 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsOneWidget);
}
