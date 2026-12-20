import 'package:app/data/models/enums.dart';
import 'package:app/data/recipe_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'mock chat returns bilingual photo feedback and taste changes',
    () async {
      final repository = MockRecipeRepository();
      final recipe = await repository.getDemoRecipe();

      final reply = await repository.sendChat(
        recipe.id,
        message: 'Check my dish',
        photoPath: 'mock-photo.jpg',
        language: 'hi',
      );
      final customisation = await repository.customise(
        recipe.id,
        preferencesText: 'Make it less sweet',
        servings: recipe.baseServings,
      );

      expect(reply.photoFeedback?.onTrack, isTrue);
      expect(reply.photoFeedback?.matchedStepId, recipe.steps.first.id);
      expect(reply.reply.hi, contains('हलवा'));
      expect(customisation.changes.single.ingredientId, 'ing_sugar');
      expect(customisation.changes.single.from?.value, 0.75);
      expect(customisation.changes.single.to?.value, 0.5);
    },
  );

  test('mock substitutions can be applied to the in-memory recipe', () async {
    final repository = MockRecipeRepository();
    final recipe = await repository.getDemoRecipe();
    final result = await repository.getSubstitutions(
      recipe.id,
      ingredientId: 'ing_milk',
      reason: "I don't have milk",
    );
    final option = result.options.single;

    final updated = await repository.patchRecipe(recipe.id, {
      'ingredients': [
        {
          'id': 'ing_milk',
          'quantity': option.quantity.toJson(),
          'name': option.name.toJson(),
          'note': option.impact.toJson(),
        },
      ],
    });

    final ingredient = updated.ingredients.firstWhere(
      (item) => item.id == 'ing_milk',
    );
    expect(option.name.en, 'Milk powder + water');
    expect(ingredient.name.en, 'Milk powder + water');
    expect(ingredient.quantity.source, QuantitySource.user);
  });
}
