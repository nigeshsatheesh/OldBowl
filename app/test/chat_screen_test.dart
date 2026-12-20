import 'package:app/data/models/enums.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:app/features/chat/chat_screen.dart';
import 'package:app/main.dart';
import 'package:app/state/locale_provider.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('taste tweak applies in Hindi without small-screen overflow', (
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
    final recipe = await repository.getDemoRecipe();
    final container = ProviderContainer(
      overrides: [recipeRepositoryProvider.overrideWithValue(repository)],
    );
    container.read(localeProvider.notifier).setLanguage('hi');
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/chat/${recipe.id}?step_id=${recipe.steps.first.id}');
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('बाउली से कुछ भी पूछें…'), findsOneWidget);
    expect(find.text('कम मीठा करें'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('कम मीठा करें'));
    await tester.pumpAndSettle();

    expect(find.text('स्वाद में बदलाव'), findsOneWidget);
    expect(find.text('चीनी ¾ कप → ½ कप'), findsOneWidget);

    final applyButton = find.widgetWithText(BowlyButton, 'लागू करें');
    await tester.ensureVisible(applyButton);
    await tester.tap(applyButton);
    await tester.pumpAndSettle();

    final updatedRecipe = await repository.getRecipe(recipe.id);
    final sugar = updatedRecipe.ingredients.firstWhere(
      (ingredient) => ingredient.id == 'ing_sugar',
    );
    expect(sugar.quantity.value, 0.5);
    expect(sugar.quantity.source, QuantitySource.user);
    expect(find.text('आपकी रेसिपी अपडेट कर दी गई है।'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    final substitutionChip = find.text('मेरे पास एक सामग्री नहीं है');
    await tester.ensureVisible(substitutionChip);
    await tester.tap(substitutionChip);
    await tester.pumpAndSettle();

    final milkChip = find.text('दूध');
    await tester.ensureVisible(milkChip);
    await tester.tap(milkChip);
    await tester.pumpAndSettle();
    expect(find.text('दूध का विकल्प'), findsOneWidget);
    expect(find.text('मिल्क पाउडर + पानी'), findsOneWidget);

    final useThisButton = find.widgetWithText(BowlyButton, 'यह चुनें');
    await tester.ensureVisible(useThisButton);
    await tester.tap(useThisButton);
    await tester.pumpAndSettle();

    final updatedMilkRecipe = await repository.getRecipe(recipe.id);
    final milk = updatedMilkRecipe.ingredients.firstWhere(
      (ingredient) => ingredient.id == 'ing_milk',
    );
    expect(milk.name.en, 'Milk powder + water');
    expect(milk.quantity.source, QuantitySource.user);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
