import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'models/models.dart';

const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);

final recipeRepositoryProvider = Provider<RecipeRepository>((ref) {
  if (useMock) return MockRecipeRepository();
  return ApiRecipeRepository(ref.watch(apiClientProvider));
});

abstract interface class RecipeRepository {
  Future<List<RecipeSummary>> getRecipes();
  Future<Recipe> getRecipe(String id);
  Future<Recipe> getDemoRecipe();
  Future<Recipe> getDemoCombinedRecipe();
  Future<RecipeProgress> getProgress(String recipeId);
  Future<RecipeProgress> putProgress(String recipeId, RecipeProgress progress);
  Future<ScaleResult> scale(String recipeId, {required int servings});
  Future<Recipe> patchRecipe(String recipeId, JsonMap patch);
  Future<void> deleteRecipe(String recipeId);
  Future<Recipe> translate(String recipeId, {required String targetLanguage});
}

class ApiRecipeRepository implements RecipeRepository {
  const ApiRecipeRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<RecipeSummary>> getRecipes() => _apiClient.getRecipes();

  @override
  Future<Recipe> getRecipe(String id) => _apiClient.getRecipe(id);

  @override
  Future<Recipe> getDemoRecipe() => _apiClient.getDemoRecipe();

  @override
  Future<Recipe> getDemoCombinedRecipe() => _apiClient.getDemoCombinedRecipe();

  @override
  Future<RecipeProgress> getProgress(String recipeId) =>
      _apiClient.getProgress(recipeId);

  @override
  Future<RecipeProgress> putProgress(
    String recipeId,
    RecipeProgress progress,
  ) => _apiClient.putProgress(recipeId, progress);

  @override
  Future<ScaleResult> scale(String recipeId, {required int servings}) =>
      _apiClient.scale(recipeId, servings: servings);

  @override
  Future<Recipe> patchRecipe(String recipeId, JsonMap patch) =>
      _apiClient.patchRecipe(recipeId, patch);

  @override
  Future<void> deleteRecipe(String recipeId) =>
      _apiClient.deleteRecipe(recipeId);

  @override
  Future<Recipe> translate(String recipeId, {required String targetLanguage}) =>
      _apiClient.translate(recipeId, targetLanguage: targetLanguage);
}

class MockRecipeRepository implements RecipeRepository {
  MockRecipeRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const _demoPath = 'assets/fixtures/demo_recipe.json';
  static const _readyPath = 'assets/fixtures/ready_recipes.json';
  final AssetBundle _bundle;
  final Map<String, Recipe> _updatedRecipes = {};
  final Map<String, RecipeProgress> _progressByRecipe = {};
  final Set<String> _deletedRecipeIds = {};
  Future<Recipe>? _demoRecipeFuture;

  @override
  Future<List<RecipeSummary>> getRecipes() async {
    final recipes = await _loadReadyRecipes();
    return recipes
        .where((recipe) => !_deletedRecipeIds.contains(recipe.id))
        .map((recipe) => _toSummary(_updatedRecipes[recipe.id] ?? recipe))
        .toList();
  }

  @override
  Future<Recipe> getRecipe(String id) async {
    if (_deletedRecipeIds.contains(id)) {
      throw _notFound(id);
    }
    final updatedRecipe = _updatedRecipes[id];
    if (updatedRecipe != null) return updatedRecipe;

    final demo = await _loadDemoRecipe();
    if (demo.id == id) return demo;
    for (final recipe in await _loadReadyRecipes()) {
      if (recipe.id == id) return recipe;
    }
    throw _notFound(id);
  }

  @override
  Future<Recipe> getDemoRecipe() async {
    final recipe = await _loadDemoRecipe();
    return _updatedRecipes[recipe.id] ?? recipe;
  }

  @override
  Future<Recipe> getDemoCombinedRecipe() async {
    final recipes = await _loadReadyRecipes();
    return recipes.firstWhere(
      (recipe) => recipe.kind == RecipeKind.combined,
      orElse: () => throw const ApiException(
        code: 'NOT_FOUND',
        message: 'The combined recipe fixture is missing.',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<RecipeProgress> getProgress(String recipeId) async {
    final saved = _progressByRecipe[recipeId];
    if (saved != null) return saved;
    final recipe = await getRecipe(recipeId);
    return RecipeProgress(servings: recipe.baseServings);
  }

  @override
  Future<RecipeProgress> putProgress(
    String recipeId,
    RecipeProgress progress,
  ) async {
    await getRecipe(recipeId);
    _progressByRecipe[recipeId] = progress;
    return progress;
  }

  @override
  Future<ScaleResult> scale(String recipeId, {required int servings}) async {
    if (servings < 1) {
      throw ArgumentError.value(servings, 'servings', 'Must be positive.');
    }
    final recipe = await getRecipe(recipeId);
    final factor = servings / recipe.baseServings;

    return ScaleResult(
      servings: servings,
      baseServings: recipe.baseServings,
      baseServingsAssumed: recipe.baseServingsAssumed,
      ingredients: recipe.ingredients.map((ingredient) {
        final quantity = ingredient.quantity;
        final isVague =
            quantity.qualifier == Qualifier.vague ||
            quantity.qualifier == Qualifier.missing ||
            quantity.value == null ||
            quantity.unit == Unit.to_taste;
        return ScaleIngredient(
          id: ingredient.id,
          quantity: isVague
              ? quantity
              : Quantity(
                  value: quantity.value! * factor,
                  unit: quantity.unit,
                  qualifier: quantity.qualifier,
                  source: quantity.source,
                  vagueText: quantity.vagueText,
                ),
          displayHint: isVague ? 'adjust_to_taste' : null,
        );
      }).toList(),
    );
  }

  @override
  Future<Recipe> patchRecipe(String recipeId, JsonMap patch) async {
    final recipe = await getRecipe(recipeId);
    final json = recipe.toJson();
    if (patch.containsKey('title')) {
      json['title'] = patch['title'];
    }
    if (patch.containsKey('base_servings')) {
      final servings = patch['base_servings'] as int;
      if (servings < 1) {
        throw ArgumentError.value(servings, 'base_servings', 'Must be positive.');
      }
      json['base_servings'] = servings;
      json['base_servings_assumed'] = false;
    }
    if (patch.containsKey('ingredients')) {
      final changes = (patch['ingredients'] as List).cast<JsonMap>();
      final byId = {for (final change in changes) change['id'] as String: change};
      json['ingredients'] = recipe.ingredients.map((ingredient) {
        final change = byId[ingredient.id];
        return change == null ? ingredient.toJson() : {...ingredient.toJson(), ...change};
      }).toList();
    }

    final updated = Recipe.fromJson(json);
    _updatedRecipes[recipeId] = updated;
    return updated;
  }

  @override
  Future<void> deleteRecipe(String recipeId) async {
    await getRecipe(recipeId);
    _deletedRecipeIds.add(recipeId);
    _updatedRecipes.remove(recipeId);
    _progressByRecipe.remove(recipeId);
  }

  @override
  Future<Recipe> translate(
    String recipeId, {
    required String targetLanguage,
  }) async => getRecipe(recipeId);

  Future<List<Recipe>> _loadReadyRecipes() async {
    final decoded = jsonDecode(await _bundle.loadString(_readyPath)) as List;
    return decoded.map((item) => Recipe.fromJson(item as JsonMap)).toList();
  }

  Future<Recipe> _loadDemoRecipe() =>
      _demoRecipeFuture ??= _bundle.loadString(_demoPath).then(_parseRecipe);

  Recipe _parseRecipe(String json) =>
      Recipe.fromJson(jsonDecode(json) as JsonMap);

  ApiException _notFound(String id) => ApiException(
    code: 'NOT_FOUND',
    message: 'Recipe $id was not found.',
    statusCode: 404,
  );

  RecipeSummary _toSummary(Recipe recipe) => RecipeSummary(
    id: recipe.id,
    title: recipe.title,
    status: recipe.status,
    kind: recipe.kind,
    displayLanguage: recipe.displayLanguage,
    ingredientCount: recipe.ingredients.length,
    stepCount: recipe.steps.length,
    hasVideo: recipe.media?.videoS3Key != null,
    openUncertainties: recipe.uncertainties
        .where((uncertainty) => uncertainty.state == UncertaintyState.open)
        .length,
    createdAt: recipe.createdAt,
  );
}
