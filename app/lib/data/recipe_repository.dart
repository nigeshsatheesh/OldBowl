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
  Future<JsonMap> createRecipe({
    required String audioPath,
    String? videoPath,
    required String language,
    String? title,
  });
  Future<Job> getJob(String id);
  Future<Job> retryJob(String id);
  Future<Recipe> getDemoRecipe();
  Future<Recipe> getDemoCombinedRecipe();
  Future<String?> getMediaUrl(
    String recipeId, {
    required String type,
    required String key,
  });
  Future<RecipeProgress> getProgress(String recipeId);
  Future<RecipeProgress> putProgress(String recipeId, RecipeProgress progress);
  Future<ScaleResult> scale(String recipeId, {required int servings});
  Future<Recipe> patchRecipe(String recipeId, JsonMap patch);
  Future<Recipe> resolveUncertainty(
    String recipeId,
    String uncertaintyId, {
    required String action,
    String? optionId,
    Quantity? custom,
  });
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
  Future<JsonMap> createRecipe({
    required String audioPath,
    String? videoPath,
    required String language,
    String? title,
  }) => _apiClient.createRecipe(
    audioPath: audioPath,
    videoPath: videoPath,
    language: language,
    title: title,
  );

  @override
  Future<Job> getJob(String id) => _apiClient.getJob(id);

  @override
  Future<Job> retryJob(String id) => _apiClient.retryJob(id);

  @override
  Future<Recipe> getDemoRecipe() => _apiClient.getDemoRecipe();

  @override
  Future<Recipe> getDemoCombinedRecipe() => _apiClient.getDemoCombinedRecipe();

  @override
  Future<String?> getMediaUrl(
    String recipeId, {
    required String type,
    required String key,
  }) => _apiClient.getMediaUrl(recipeId, type: type, key: key);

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
  Future<Recipe> resolveUncertainty(
    String recipeId,
    String uncertaintyId, {
    required String action,
    String? optionId,
    Quantity? custom,
  }) => _apiClient.resolveUncertainty(
    recipeId,
    uncertaintyId,
    action: action,
    optionId: optionId,
    custom: custom,
  );

  @override
  Future<void> deleteRecipe(String recipeId) =>
      _apiClient.deleteRecipe(recipeId);

  @override
  Future<Recipe> translate(String recipeId, {required String targetLanguage}) =>
      _apiClient.translate(recipeId, targetLanguage: targetLanguage);
}

class MockRecipeRepository implements RecipeRepository {
  MockRecipeRepository({AssetBundle? bundle, DateTime Function()? now})
    : _bundle = bundle ?? rootBundle,
      _now = now ?? DateTime.now;

  static const _demoPath = 'assets/fixtures/demo_recipe.json';
  static const _readyPath = 'assets/fixtures/ready_recipes.json';
  final AssetBundle _bundle;
  final DateTime Function() _now;
  final Map<String, Recipe> _updatedRecipes = {};
  final Map<String, _MockJobRecord> _mockJobs = {};
  final Map<String, RecipeProgress> _progressByRecipe = {};
  final Set<String> _deletedRecipeIds = {};
  Future<Recipe>? _demoRecipeFuture;
  Future<List<Recipe>>? _readyRecipesFuture;

  @override
  Future<List<RecipeSummary>> getRecipes() async {
    final recipes = [
      ...await _loadReadyRecipes(),
      for (final record in _mockJobs.values)
        if (!_deletedRecipeIds.contains(record.recipeId))
          await getRecipe(record.recipeId),
    ];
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
    if (id == 'demo-combined') return getDemoCombinedRecipe();

    final demo = await _loadDemoRecipe();
    if (demo.id == id) return demo;
    for (final recipe in await _loadReadyRecipes()) {
      if (recipe.id == id) return recipe;
    }
    throw _notFound(id);
  }

  @override
  Future<JsonMap> createRecipe({
    required String audioPath,
    String? videoPath,
    required String language,
    String? title,
  }) async {
    if (audioPath.isEmpty) {
      throw ArgumentError.value(audioPath, 'audioPath', 'Must not be empty.');
    }

    final now = _now();
    final suffix = now.microsecondsSinceEpoch.toString();
    final recipeId = 'mock-recipe-$suffix';
    final jobId = 'mock-job-$suffix';
    final demo = await getDemoRecipe();
    final recipeJson = demo.toJson()
      ..['id'] = recipeId
      ..['status'] = RecipeStatus.processing.name
      ..['source_language'] = language
      ..['display_language'] = language
      ..['created_at'] = now.toUtc().toIso8601String();
    if (title != null && title.trim().isNotEmpty) {
      final localizedTitle = Map<String, dynamic>.from(
        recipeJson['title'] as Map,
      );
      localizedTitle[language] = title.trim();
      recipeJson['title'] = localizedTitle;
    }
    _updatedRecipes[recipeId] = Recipe.fromJson(recipeJson);
    _mockJobs[jobId] = _MockJobRecord(
      id: jobId,
      recipeId: recipeId,
      createdAt: now,
      hasVideo: videoPath != null && videoPath.isNotEmpty,
    );

    return {'recipe_id': recipeId, 'job_id': jobId};
  }

  @override
  Future<Job> getJob(String id) async {
    final record = _mockJobs[id];
    if (record == null) {
      throw ApiException(
        code: 'NOT_FOUND',
        message: 'Job $id was not found.',
        statusCode: 404,
      );
    }

    final now = _now();
    final elapsed = now.difference(record.createdAt);
    final finished = elapsed >= const Duration(seconds: 15);
    final progressPct = (elapsed.inMilliseconds / 15000 * 100).round().clamp(
      0,
      100,
    );
    final stages = [
      JobStage.denoising,
      JobStage.transcribing,
      JobStage.extracting,
      JobStage.detecting_uncertainty,
      if (record.hasVideo) JobStage.verifying_video,
      JobStage.translating,
      JobStage.finalising,
    ];
    final stageDurationMs = 15000 / stages.length;
    final stageIndex = (elapsed.inMilliseconds / stageDurationMs).floor().clamp(
      0,
      stages.length - 1,
    );
    final stage = finished ? JobStage.done : stages[stageIndex];

    if (finished) {
      final recipe = await getRecipe(record.recipeId);
      _updatedRecipes[record.recipeId] = Recipe.fromJson({
        ...recipe.toJson(),
        'status': RecipeStatus.needs_review.name,
      });
    }

    return Job(
      id: record.id,
      recipeId: record.recipeId,
      status: finished ? JobStatus.succeeded : JobStatus.running,
      stage: stage,
      progressPct: progressPct,
      hasVideo: record.hasVideo,
      createdAt: record.createdAt,
      updatedAt: now,
      finishedAt: finished
          ? record.createdAt.add(const Duration(seconds: 15))
          : null,
    );
  }

  @override
  Future<Job> retryJob(String id) async {
    final record = _mockJobs[id];
    if (record == null) {
      throw ApiException(
        code: 'NOT_FOUND',
        message: 'Job $id was not found.',
        statusCode: 404,
      );
    }
    final retried = _MockJobRecord(
      id: record.id,
      recipeId: record.recipeId,
      createdAt: _now(),
      hasVideo: record.hasVideo,
    );
    _mockJobs[id] = retried;
    final recipe = await getRecipe(record.recipeId);
    _updatedRecipes[record.recipeId] = Recipe.fromJson({
      ...recipe.toJson(),
      'status': RecipeStatus.processing.name,
    });
    return getJob(id);
  }

  @override
  Future<Recipe> getDemoRecipe() async {
    final recipe = await _loadDemoRecipe();
    return _updatedRecipes[recipe.id] ?? recipe;
  }

  @override
  Future<Recipe> getDemoCombinedRecipe() async {
    final recipes = await _loadReadyRecipes();
    final recipe = recipes.firstWhere(
      (recipe) => recipe.kind == RecipeKind.combined,
      orElse: () => throw const ApiException(
        code: 'NOT_FOUND',
        message: 'The combined recipe fixture is missing.',
        statusCode: 404,
      ),
    );
    if (recipe.id == 'demo-combined') return recipe;
    return Recipe.fromJson({...recipe.toJson(), 'id': 'demo-combined'});
  }

  @override
  Future<String?> getMediaUrl(
    String recipeId, {
    required String type,
    required String key,
  }) async => null;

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
        throw ArgumentError.value(
          servings,
          'base_servings',
          'Must be positive.',
        );
      }
      json['base_servings'] = servings;
      json['base_servings_assumed'] = false;
    }
    if (patch.containsKey('ingredients')) {
      final changes = (patch['ingredients'] as List).cast<JsonMap>();
      final byId = {
        for (final change in changes) change['id'] as String: change,
      };
      json['ingredients'] = recipe.ingredients.map((ingredient) {
        final change = byId[ingredient.id];
        return change == null
            ? ingredient.toJson()
            : {...ingredient.toJson(), ...change};
      }).toList();
    }

    final updated = Recipe.fromJson(json);
    _updatedRecipes[recipeId] = updated;
    return updated;
  }

  @override
  Future<Recipe> resolveUncertainty(
    String recipeId,
    String uncertaintyId, {
    required String action,
    String? optionId,
    Quantity? custom,
  }) async {
    if (action != 'resolve' && action != 'skip') {
      throw ArgumentError.value(action, 'action', 'Must be resolve or skip.');
    }

    final recipe = await getRecipe(recipeId);
    final uncertaintyIndex = recipe.uncertainties.indexWhere(
      (item) => item.id == uncertaintyId,
    );
    if (uncertaintyIndex < 0) {
      throw _notFound(uncertaintyId);
    }

    final uncertainties = recipe.uncertainties
        .map((item) => item.toJson())
        .toList();
    final uncertainty = recipe.uncertainties[uncertaintyIndex];
    final updatedUncertainty = Map<String, dynamic>.from(
      uncertainties[uncertaintyIndex],
    );
    updatedUncertainty['state'] = action == 'skip'
        ? UncertaintyState.skipped.name
        : UncertaintyState.resolved.name;

    var resolvedQuantity = custom;
    if (action == 'resolve' && custom == null) {
      if (optionId == null) {
        throw ArgumentError('An option_id or custom quantity is required.');
      }
      final option = uncertainty.options.where((item) => item.id == optionId);
      if (option.isEmpty) throw _notFound(optionId);
      final selected = option.first;
      final isVague =
          selected.value.value == null || selected.value.unit == Unit.to_taste;
      resolvedQuantity = Quantity(
        value: selected.value.value,
        unit: selected.value.unit,
        qualifier: isVague
            ? Qualifier.vague
            : selected.source == QuantitySource.agent_suggestion
            ? Qualifier.approx
            : Qualifier.exact,
        source: QuantitySource.user,
        vagueText: selected.value.vagueText,
      );
      updatedUncertainty['resolution'] = {
        'option_id': optionId,
        'custom': null,
        'resolved_at': _now().toUtc().toIso8601String(),
      };
    } else if (action == 'resolve' && resolvedQuantity != null) {
      resolvedQuantity = Quantity(
        value: resolvedQuantity.value,
        unit: resolvedQuantity.unit,
        qualifier: resolvedQuantity.value == null
            ? Qualifier.vague
            : Qualifier.exact,
        source: QuantitySource.user,
        vagueText: resolvedQuantity.vagueText,
      );
      updatedUncertainty['resolution'] = {
        'option_id': null,
        'custom': resolvedQuantity.toJson(),
        'resolved_at': _now().toUtc().toIso8601String(),
      };
    }
    uncertainties[uncertaintyIndex] = updatedUncertainty;

    final json = recipe.toJson();
    json['uncertainties'] = uncertainties;
    if (action == 'resolve' && uncertainty.target.kind == 'ingredient') {
      final quantity = resolvedQuantity;
      if (quantity == null) {
        throw StateError('A resolved uncertainty requires a quantity.');
      }
      json['ingredients'] = recipe.ingredients.map((ingredient) {
        if (ingredient.id != uncertainty.target.id) {
          return ingredient.toJson();
        }
        return {...ingredient.toJson(), 'quantity': quantity.toJson()};
      }).toList();
    }
    json['status'] =
        uncertainties.any((item) => item['state'] == UncertaintyState.open.name)
        ? RecipeStatus.needs_review.name
        : RecipeStatus.ready.name;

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

  Future<List<Recipe>> _loadReadyRecipes() =>
      _readyRecipesFuture ??= _bundle.loadString(_readyPath).then((content) {
        final decoded = jsonDecode(content) as List;
        return decoded.map((item) => Recipe.fromJson(item as JsonMap)).toList();
      });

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

class _MockJobRecord {
  const _MockJobRecord({
    required this.id,
    required this.recipeId,
    required this.createdAt,
    this.hasVideo = false,
  });

  final String id;
  final String recipeId;
  final DateTime createdAt;
  final bool hasVideo;
}
