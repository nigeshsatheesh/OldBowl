import 'package:app/data/models/models.dart';
import 'package:app/data/models/enums.dart' as model;
import 'package:app/data/recipe_repository.dart';
import 'package:app/features/recipe_detail/recipe_detail_screen.dart';
import 'package:app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'shows localized recipe states and opens review on a small screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );

      await _openHome(
        tester,
        TestRecipeRepository([
          _summary(
            id: 'ready-one',
            title: "Dadi's Kheer",
            hindiTitle: 'दादी की खीर',
            status: model.RecipeStatus.ready,
          ),
          _summary(
            id: 'ready-two',
            title: "Dadi's Halwa",
            hindiTitle: 'दादी का हलवा',
            status: model.RecipeStatus.ready,
          ),
          _summary(
            id: 'review',
            title: "Dadi's Paratha",
            hindiTitle: 'दादी का पराठा',
            status: model.RecipeStatus.needs_review,
          ),
          _summary(
            id: 'processing',
            title: "Dadi's Chai",
            hindiTitle: 'दादी की चाय',
            status: model.RecipeStatus.processing,
          ),
        ]),
      );

      expect(find.text('दादी की खीर'), findsOneWidget);
      expect(find.text('रेसिपियाँ मिलाएँ'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pump();
      expect(find.text('दादी का पराठा'), findsOneWidget);
      expect(find.text('आपकी मदद चाहिए'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pump();
      expect(find.text('बन रही है…'), findsOneWidget);
      await tester.ensureVisible(find.text('दादी का पराठा'));
      await tester.pump();
      await tester.tap(find.text('दादी का पराठा'));
      await tester.pumpAndSettle();
      expect(find.text('दादी ने थोड़ा सा कहा…'), findsOneWidget);

      await tester.tap(find.byTooltip('वापस'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.drag(find.byType(ListView).first, const Offset(0, 800));
      await tester.pump();
      expect(find.text('दादी की खीर'), findsOneWidget);
      await tester.tap(find.text('दादी की खीर'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _returnToWelcome(tester);
    },
  );

  testWidgets('shows the empty state and opens Add', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _openHome(tester, TestRecipeRepository(const []));

    expect(
      find.text('आपका कटोरा खाली है। चलिए दादी की पहली रेसिपी जोड़ें!'),
      findsOneWidget,
    );
    expect(find.text('दादी की रेसिपी जोड़ें'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('दादी की रेसिपी जोड़ें'));
    await tester.pumpAndSettle();
    expect(find.text('दादी की रेसिपी जोड़ें'), findsOneWidget);
    await _returnToWelcome(tester);
  });
}

Future<void> _openHome(WidgetTester tester, RecipeRepository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [recipeRepositoryProvider.overrideWithValue(repository)],
      child: const MyApp(),
    ),
  );
  await tester.ensureVisible(find.byKey(const ValueKey('welcome-language-hi')));
  await tester.tap(find.byKey(const ValueKey('welcome-language-hi')));
  await tester.pump();
  await tester.ensureVisible(find.text('आगे →'));
  await tester.tap(find.text('आगे →'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _returnToWelcome(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/welcome');
  await tester.pumpAndSettle();
}

RecipeSummary _summary({
  required String id,
  required String title,
  required String hindiTitle,
  required model.RecipeStatus status,
}) {
  return RecipeSummary(
    id: id,
    title: LocalizedText(en: title, hi: hindiTitle),
    status: status,
    kind: RecipeKind.recorded,
    displayLanguage: 'hi',
    ingredientCount: 3,
    stepCount: 2,
    hasVideo: false,
    openUncertainties: status == model.RecipeStatus.needs_review ? 1 : 0,
  );
}

class TestRecipeRepository implements RecipeRepository {
  TestRecipeRepository(this.recipes);

  final List<RecipeSummary> recipes;
  final _detailRepository = MockRecipeRepository();

  @override
  Future<List<RecipeSummary>> getRecipes() async => recipes;

  @override
  Future<Recipe> getRecipe(String id) => _detailRepository.getDemoRecipe();

  @override
  Future<JsonMap> createRecipe({
    required String audioPath,
    String? videoPath,
    required String language,
    String? title,
  }) => throw UnimplementedError();

  @override
  Future<Job> getJob(String id) => throw UnimplementedError();

  @override
  Future<Job> retryJob(String id) => throw UnimplementedError();

  @override
  Future<Recipe> getDemoRecipe() => throw UnimplementedError();

  @override
  Future<Recipe> getDemoCombinedRecipe() => throw UnimplementedError();

  @override
  Future<User> getUser() => _detailRepository.getUser();

  @override
  Future<User> putUser(User user) => _detailRepository.putUser(user);

  @override
  Future<ChatReply> sendChat(
    String recipeId, {
    required String message,
    String? sessionId,
    String? photoPath,
    required String language,
  }) => _detailRepository.sendChat(
    recipeId,
    message: message,
    sessionId: sessionId,
    photoPath: photoPath,
    language: language,
  );

  @override
  Future<CustomiseResult> customise(
    String recipeId, {
    required String preferencesText,
    required int servings,
  }) => _detailRepository.customise(
    recipeId,
    preferencesText: preferencesText,
    servings: servings,
  );

  @override
  Future<SubstitutionResult> getSubstitutions(
    String recipeId, {
    required String ingredientId,
    required String reason,
  }) => _detailRepository.getSubstitutions(
    recipeId,
    ingredientId: ingredientId,
    reason: reason,
  );

  @override
  Future<String?> getMediaUrl(
    String recipeId, {
    required String type,
    required String key,
  }) async => null;

  @override
  Future<RecipeProgress> getProgress(String recipeId) =>
      Future.value(const RecipeProgress(servings: 4));

  @override
  Future<RecipeProgress> putProgress(
    String recipeId,
    RecipeProgress progress,
  ) => throw UnimplementedError();

  @override
  Future<ScaleResult> scale(String recipeId, {required int servings}) =>
      throw UnimplementedError();

  @override
  Future<Recipe> patchRecipe(String recipeId, JsonMap patch) =>
      throw UnimplementedError();

  @override
  Future<Recipe> resolveUncertainty(
    String recipeId,
    String uncertaintyId, {
    required String action,
    String? optionId,
    Quantity? custom,
  }) => _detailRepository.resolveUncertainty(
    recipeId,
    uncertaintyId,
    action: action,
    optionId: optionId,
    custom: custom,
  );

  @override
  Future<void> deleteRecipe(String recipeId) => throw UnimplementedError();

  @override
  Future<Recipe> translate(String recipeId, {required String targetLanguage}) =>
      _detailRepository.translate(recipeId, targetLanguage: targetLanguage);
}
