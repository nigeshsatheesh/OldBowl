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
}

class MockRecipeRepository implements RecipeRepository {
  MockRecipeRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const _demoPath = 'assets/fixtures/demo_recipe.json';
  static const _readyPath = 'assets/fixtures/ready_recipes.json';
  final AssetBundle _bundle;

  @override
  Future<List<RecipeSummary>> getRecipes() async {
    final recipes = await _loadReadyRecipes();
    return recipes.map(_toSummary).toList();
  }

  @override
  Future<Recipe> getRecipe(String id) async {
    final demo = await getDemoRecipe();
    if (demo.id == id) return demo;
    for (final recipe in await _loadReadyRecipes()) {
      if (recipe.id == id) return recipe;
    }
    throw const ApiException(
      code: 'NOT_FOUND',
      message: 'Recipe not found.',
      statusCode: 404,
    );
  }

  @override
  Future<Recipe> getDemoRecipe() async =>
      _parseRecipe(await _bundle.loadString(_demoPath));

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

  Future<List<Recipe>> _loadReadyRecipes() async {
    final decoded = jsonDecode(await _bundle.loadString(_readyPath)) as List;
    return decoded.map((item) => Recipe.fromJson(item as JsonMap)).toList();
  }

  Recipe _parseRecipe(String json) =>
      Recipe.fromJson(jsonDecode(json) as JsonMap);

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
