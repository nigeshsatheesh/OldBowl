import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/enums.dart' as model;
import '../../data/models/models.dart' hide RecipeStatus;
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_nav_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/sticker_card.dart';

final homeRecipesProvider = FutureProvider<List<RecipeSummary>>((ref) {
  return ref.watch(recipeRepositoryProvider).getRecipes();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final recipes = ref.watch(homeRecipesProvider);
    final readyCount =
        recipes.asData?.value
            .where((recipe) => recipe.status == model.RecipeStatus.ready)
            .length ??
        0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: OB.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: OB.black, width: OB.outline),
                      boxShadow: const [OB.buttonShadow],
                    ),
                    alignment: Alignment.center,
                    child: const ExcludeSemantics(
                      child: Icon(
                        Icons.soup_kitchen_rounded,
                        color: OB.black,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.homeGreeting,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: OB.black),
                        ),
                        Text(
                          strings.homeGreetingSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: OB.black),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  LangToggle(
                    locale: ref.watch(localeProvider),
                    onChanged: ref.read(localeProvider.notifier).setLanguage,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RefreshIndicator(
                      onRefresh: () => ref
                          .refresh(homeRecipesProvider.future)
                          .then<void>((_) {}),
                      child: recipes.when(
                        loading: () => _loadingList(),
                        error: (error, stackTrace) => _errorState(
                          context,
                          strings,
                          onRetry: () => ref.invalidate(homeRecipesProvider),
                        ),
                        data: (items) => items.isEmpty
                            ? _emptyState(context, strings)
                            : _recipeList(context, items),
                      ),
                    ),
                  ),
                  if (readyCount >= 2)
                    Positioned(
                      right: 20,
                      bottom: 12,
                      child: PopChip(
                        label: strings.mixRecipes,
                        selected: false,
                        onSelected: (_) => context.push('/mix'),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: BowlyNavBar(
                onMyBowl: () => context.go('/home'),
                onAdd: () => context.push('/add'),
                onSettings: () => context.push('/settings'),
                activeItem: BowlyNavItem.myBowl,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingList() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 24, 88),
      children: [
        for (var index = 0; index < 3; index++) ...[
          StickerCard(
            backgroundColor: OB.white,
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: OB.lagoonTint,
                    borderRadius: BorderRadius.circular(OB.radiusInput),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 18,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: OB.lagoonTint,
                          borderRadius: BorderRadius.circular(OB.radiusPill),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 28,
                        width: 132,
                        decoration: BoxDecoration(
                          color: OB.sand,
                          borderRadius: BorderRadius.circular(OB.radiusPill),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (index < 2) const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _emptyState(BuildContext context, AppLocalizations strings) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            showCard: false,
            illustration: SizedBox(
              width: 124,
              height: 124,
              child: StickerCard(
                padding: const EdgeInsets.all(20),
                child: const Icon(
                  Icons.soup_kitchen_rounded,
                  size: 56,
                  color: OB.black,
                ),
              ),
            ),
            headline: strings.homeEmptyHeadline,
            actionLabel: strings.homeAddRecipe,
            onAction: () => context.push('/add'),
          ),
        ),
      ],
    );
  }

  Widget _errorState(
    BuildContext context,
    AppLocalizations strings, {
    required VoidCallback onRetry,
  }) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ExcludeSemantics(
                  child: Icon(Icons.warning_rounded, size: 56, color: OB.black),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.homeLoadError,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: OB.black),
                ),
                const SizedBox(height: 20),
                BowlyButton(label: strings.retry, onPressed: onRetry),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _recipeList(BuildContext context, List<RecipeSummary> recipes) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 24, 88),
      itemCount: recipes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final recipe = recipes[index];
        final languageCode = Localizations.localeOf(context).languageCode;
        final title = languageCode == 'hi'
            ? recipe.title.hi ?? recipe.title.en ?? ''
            : recipe.title.en ?? '';
        final thumbnailIcons = [
          Icons.rice_bowl_rounded,
          Icons.breakfast_dining_rounded,
          Icons.emoji_food_beverage_rounded,
        ];
        final tintIndex = index % 3;
        final iconIndex = title.hashCode.abs() % thumbnailIcons.length;
        final status = switch (recipe.status) {
          model.RecipeStatus.ready => RecipeStatus.ready,
          model.RecipeStatus.needs_review => RecipeStatus.needsReview,
          model.RecipeStatus.processing => RecipeStatus.processing,
          model.RecipeStatus.failed => RecipeStatus.failed,
        };
        final destination = switch (recipe.status) {
          model.RecipeStatus.ready => '/recipe/${recipe.id}',
          model.RecipeStatus.needs_review => '/review/${recipe.id}',
          model.RecipeStatus.processing || model.RecipeStatus.failed => null,
        };

        return Semantics(
          button: destination != null,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: destination == null
                  ? null
                  : () => context.push(destination),
              borderRadius: BorderRadius.circular(OB.radiusCard),
              child: RecipeCard(
                title: {'en': recipe.title.en, 'hi': recipe.title.hi},
                status: status,
                thumbnail: Icon(
                  thumbnailIcons[iconIndex],
                  size: 32,
                  color: OB.black,
                ),
                tintIndex: tintIndex,
              ),
            ),
          ),
        );
      },
    );
  }
}
