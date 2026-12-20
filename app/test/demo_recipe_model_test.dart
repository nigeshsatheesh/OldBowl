import 'dart:convert';

import 'package:app/data/models/models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parses the golden-path demo recipe fixture', () async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/fixtures/demo_recipe.json'),
    ) as JsonMap;

    final recipe = Recipe.fromJson(json);

    expect(recipe.status, RecipeStatus.needs_review);
    expect(recipe.baseServings, 4);
    expect(recipe.baseServingsAssumed, isTrue);
    expect(recipe.ingredients, hasLength(6));
    expect(recipe.steps, hasLength(7));
    expect(recipe.steps[2].stage, Stage.saute);
    expect(recipe.steps[2].cue?.en, contains('deeper colour'));
    expect(recipe.uncertainties, hasLength(3));
    expect(recipe.uncertainties.map((item) => item.type), [
      UncertaintyType.vague_quantity,
      UncertaintyType.vague_quantity,
      UncertaintyType.missing_quantity,
    ]);

    final encoded = recipe.toJson();
    expect(encoded['base_servings_assumed'], isTrue);
    expect(encoded['ingredients'], isA<List<dynamic>>());
  });
}
