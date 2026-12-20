import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/enums.dart' as model;
import '../../data/models/models.dart' hide RecipeStatus;
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/assumed_badge.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_dialog.dart';
import '../../widgets/bowly_input.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/checklist_tile.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/quantity_text.dart';
import '../../widgets/servings_stepper.dart';
import '../../widgets/sticker_card.dart';
import '../../widgets/vague_badge.dart';
import '../home/home_screen.dart';

const _enableM2 = bool.fromEnvironment('ENABLE_M2');

class RecipeDetailData {
  const RecipeDetailData({
    required this.recipe,
    required this.progress,
    this.scale,
  });

  final Recipe recipe;
  final RecipeProgress progress;
  final ScaleResult? scale;
}

final recipeDetailProvider = FutureProvider.autoDispose
    .family<RecipeDetailData, String>((ref, id) async {
      final repository = ref.watch(recipeRepositoryProvider);
      final recipe = await repository.getRecipe(id);
      final progress = await repository.getProgress(id);
      final scale = progress.servings == recipe.baseServings
          ? null
          : await repository.scale(id, servings: progress.servings);
      return RecipeDetailData(recipe: recipe, progress: progress, scale: scale);
    });

class RecipeDetailScreen extends ConsumerStatefulWidget {
  const RecipeDetailScreen({required this.recipeId, super.key});

  final String recipeId;

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  static const _headerTints = [
    OB.sunshineTint,
    OB.lagoonTint,
    OB.coralTint,
    OB.seaTint,
  ];

  int _selectedTab = 0;
  int? _servings;
  Set<String>? _checkedIngredientIds;
  Map<String, Quantity>? _scaledQuantities;
  Recipe? _recipeOverride;
  Timer? _progressTimer;
  RecipeProgress? _progressBase;
  bool _progressDirty = false;
  bool _savingProgress = false;
  bool _progressSaveFailed = false;
  bool _scaling = false;
  bool _savingMutation = false;
  bool _translationScheduled = false;
  bool _translationRunning = false;
  bool _translationFailed = false;
  int _translationAttempt = 0;

  @override
  void dispose() {
    _progressTimer?.cancel();
    _translationAttempt++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final detail = ref.watch(recipeDetailProvider(widget.recipeId));

    return Scaffold(
      body: SafeArea(
        child: detail.when(
          loading: () => _loading(context, strings),
          error: (error, stackTrace) => _loadError(context, strings),
          data: (data) {
            final recipe = _recipeOverride?.id == widget.recipeId
                ? _recipeOverride!
                : data.recipe;
            if (locale.languageCode == 'hi' &&
                _hasMissingHindi(recipe) &&
                !_translationRunning &&
                !_translationFailed) {
              _scheduleTranslation(recipe);
            }

            final servings = _servings ?? data.progress.servings;
            final checkedIds =
                _checkedIngredientIds ??
                data.progress.checkedIngredientIds.toSet();
            final scaledQuantities =
                _scaledQuantities ??
                {
                  for (final item in data.scale?.ingredients ?? [])
                    item.id: item.quantity,
                };

            return Column(
              children: [
                _topBar(context, strings, recipe),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          child: _recipeHeader(
                            context,
                            strings,
                            recipe,
                            data.progress,
                            servings,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: _tabs(context, strings, recipe),
                        ),
                      ),
                      if (_progressSaveFailed)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                            child: Column(
                              children: [
                                BowlyToast(
                                  variant: BowlyFeedbackVariant.error,
                                  message: strings.progressSaveFailed,
                                ),
                                const SizedBox(height: 12),
                                BowlyButton(
                                  label: strings.retry,
                                  onPressed: () =>
                                      _flushProgress(data.progress),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_selectedTab == 0) ...[
                        if (_openUncertaintyCount(recipe) > 0)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                              child: _uncertaintyBanner(
                                context,
                                strings,
                                recipe,
                              ),
                            ),
                          ),
                        if (recipe.ingredients.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  strings.noIngredients,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(color: OB.black),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 24, 24),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                if (index.isOdd) {
                                  return const SizedBox(height: 12);
                                }
                                final ingredient =
                                    recipe.ingredients[index ~/ 2];
                                final quantity =
                                    scaledQuantities[ingredient.id] ??
                                    ingredient.quantity;
                                final languageCode = locale.languageCode;
                                final name = _localized(
                                  ingredient.name,
                                  languageCode,
                                );
                                final needsTasteBadge =
                                    quantity.qualifier ==
                                        model.Qualifier.vague ||
                                    quantity.qualifier ==
                                        model.Qualifier.missing ||
                                    quantity.value == null ||
                                    quantity.unit == model.Unit.to_taste;

                                return ChecklistTile(
                                  name: name,
                                  quantity: needsTasteBadge
                                      ? const VagueBadge()
                                      : QuantityText(
                                          value: quantity.value,
                                          unit: QuantityUnit.fromWireValue(
                                            quantity.unit.name,
                                          ),
                                          qualifier:
                                              QuantityQualifier.fromWireValue(
                                                quantity.qualifier?.name ??
                                                    'exact',
                                              ),
                                        ),
                                  completed: checkedIds.contains(ingredient.id),
                                  onCompletedChanged: (completed) {
                                    final updated = Set<String>.from(
                                      checkedIds,
                                    );
                                    if (completed) {
                                      updated.add(ingredient.id);
                                    } else {
                                      updated.remove(ingredient.id);
                                    }
                                    setState(
                                      () => _checkedIngredientIds = updated,
                                    );
                                    _queueProgressSave(data.progress);
                                  },
                                  onEdit: () => _editIngredient(
                                    context,
                                    strings,
                                    recipe,
                                    ingredient,
                                    locale.languageCode,
                                    data.progress,
                                  ),
                                );
                              }, childCount: recipe.ingredients.length * 2 - 1),
                            ),
                          ),
                      ] else
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: StickerCard(
                                backgroundColor: OB.white,
                                child: Text(
                                  strings.detailTabComingSoon,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(color: OB.black),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _topBar(
    BuildContext context,
    AppLocalizations strings,
    Recipe? recipe,
  ) {
    final locale = ref.watch(localeProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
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
            child: IconButton(
              tooltip: strings.backLabel,
              onPressed: () => context.pop(),
              color: OB.black,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          const Spacer(),
          LangToggle(
            locale: locale,
            onChanged: ref.read(localeProvider.notifier).setLanguage,
          ),
          const SizedBox(width: 8),
          if (recipe != null)
            PopupMenuButton<String>(
              enabled: !_savingMutation,
              tooltip: strings.recipeOptions,
              onSelected: (value) {
                if (value == 'edit') {
                  _editTitle(context, strings, recipe);
                } else if (value == 'delete') {
                  _confirmDelete(context, strings, recipe);
                }
              },
              color: OB.white,
              iconColor: OB.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(OB.radiusInput),
                side: const BorderSide(color: OB.black, width: OB.outline),
              ),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(strings.editRecipeTitle),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(strings.deleteRecipe),
                ),
              ],
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: OB.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: OB.black, width: OB.outline),
                  boxShadow: const [OB.buttonShadow],
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.more_horiz_rounded, color: OB.black),
              ),
            ),
        ],
      ),
    );
  }

  Widget _recipeHeader(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
    RecipeProgress progress,
    int servings,
  ) {
    final localeCode = ref.watch(localeProvider).languageCode;
    final tint = _headerTints[recipe.id.hashCode.abs() % _headerTints.length];

    return StickerCard(
      backgroundColor: tint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _localized(recipe.title, localeCode),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: OB.black),
          ),
          if (localeCode == 'hi' && _hasMissingHindi(recipe)) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PopChip(
                label: _translationRunning
                    ? strings.translating
                    : strings.translationUnavailable,
                selected: false,
                onSelected: _translationFailed
                    ? (_) => _retryTranslation(recipe)
                    : null,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ServingsStepper(
                    servings: servings,
                    onChanged: (value) => _scaleTo(recipe, progress, value),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.servingsLabel,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: OB.black),
                  ),
                ],
              ),
              if (recipe.baseServingsAssumed)
                AssumedBadge(
                  onEditBaseline: () =>
                      _editBaseline(context, strings, recipe, progress),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final value in const [2, 4, 6, 8]) ...[
                  PopChip(
                    label: '$value',
                    selected: servings == value,
                    onSelected: (_) => _scaleTo(recipe, progress, value),
                  ),
                  const SizedBox(width: 8),
                ],
                PopChip(
                  label: strings.customServings,
                  selected: !const [2, 4, 6, 8].contains(servings),
                  onSelected: (_) => _editServings(
                    context,
                    strings,
                    recipe,
                    progress,
                    servings,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    BowlyButton(
                      label: strings.startCooking,
                      onPressed: _enableM2
                          ? () => context.push('/cook/${recipe.id}')
                          : null,
                    ),
                    if (!_enableM2) ...[
                      const SizedBox(height: 4),
                      Text(
                        strings.comingSoon,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: OB.black),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    BowlyButton(
                      label: strings.askBowly,
                      variant: BowlyButtonVariant.secondary,
                      onPressed: _enableM2
                          ? () => context.push('/chat/${recipe.id}')
                          : null,
                    ),
                    if (!_enableM2) ...[
                      const SizedBox(height: 4),
                      Text(
                        strings.comingSoon,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: OB.black),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabs(BuildContext context, AppLocalizations strings, Recipe recipe) {
    final labels = [
      strings.ingredientsTab,
      strings.stepsTab,
      recipe.kind == model.RecipeKind.combined
          ? strings.howWeMixedItTab
          : strings.originalTab,
    ];

    return StickerCard(
      backgroundColor: OB.white,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: Semantics(
                button: true,
                selected: _selectedTab == index,
                label: labels[index],
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => setState(() => _selectedTab = index),
                    borderRadius: BorderRadius.circular(OB.radiusPill),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: _selectedTab == index
                            ? OB.sunshine
                            : Colors.transparent,
                        border: _selectedTab == index
                            ? Border.all(color: OB.black, width: OB.outline)
                            : null,
                        borderRadius: BorderRadius.circular(OB.radiusPill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        labels[index],
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: OB.black),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _uncertaintyBanner(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
  ) {
    final count = _openUncertaintyCount(recipe);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/review/${recipe.id}'),
        borderRadius: BorderRadius.circular(OB.radiusCard),
        child: StickerCard(
          backgroundColor: OB.sunshineTint,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.front_hand_rounded, color: OB.black),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.itemsNeedInput(count),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: OB.black),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: OB.black),
            ],
          ),
        ),
      ),
    );
  }

  int _openUncertaintyCount(Recipe recipe) => recipe.uncertainties
      .where((uncertainty) => uncertainty.state == model.UncertaintyState.open)
      .length;

  Widget _loading(BuildContext context, AppLocalizations strings) {
    return Column(
      children: [
        _topBar(context, strings, null),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              StickerCard(
                backgroundColor: OB.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 28,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: OB.lagoonTint,
                        borderRadius: BorderRadius.circular(OB.radiusPill),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      height: 48,
                      width: 160,
                      decoration: BoxDecoration(
                        color: OB.sand,
                        borderRadius: BorderRadius.circular(OB.radiusPill),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (var index = 0; index < 3; index++) ...[
                StickerCard(
                  backgroundColor: OB.white,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: OB.lagoonTint,
                      borderRadius: BorderRadius.circular(OB.radiusPill),
                    ),
                  ),
                ),
                if (index < 2) const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _loadError(BuildContext context, AppLocalizations strings) {
    return Column(
      children: [
        _topBar(context, strings, null),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BowlyToast(
                    variant: BowlyFeedbackVariant.error,
                    message: strings.recipeLoadFailed,
                  ),
                  const SizedBox(height: 16),
                  BowlyButton(
                    label: strings.retry,
                    onPressed: () =>
                        ref.invalidate(recipeDetailProvider(widget.recipeId)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _scaleTo(
    Recipe recipe,
    RecipeProgress progress,
    int servings,
  ) async {
    if (_scaling || servings < 1) return;
    setState(() => _scaling = true);
    try {
      final result = await ref
          .read(recipeRepositoryProvider)
          .scale(recipe.id, servings: servings);
      if (!mounted) return;
      setState(() {
        _servings = result.servings;
        _scaledQuantities = {
          for (final item in result.ingredients) item.id: item.quantity,
        };
      });
      _queueProgressSave(progress);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Scaling recipe');
      if (mounted) await _showActionError();
    } finally {
      if (mounted) setState(() => _scaling = false);
    }
  }

  void _queueProgressSave(RecipeProgress initialProgress) {
    _progressBase = initialProgress;
    _progressDirty = true;
    _progressTimer?.cancel();
    _progressTimer = Timer(
      const Duration(milliseconds: 500),
      () => unawaited(_flushProgress(initialProgress)),
    );
  }

  Future<void> _flushProgress(RecipeProgress initialProgress) async {
    if (_savingProgress || !_progressDirty) return;
    _progressTimer?.cancel();
    _progressTimer = null;
    _savingProgress = true;
    if (mounted) setState(() => _progressSaveFailed = false);
    try {
      while (_progressDirty && mounted) {
        _progressDirty = false;
        final base = _progressBase ?? initialProgress;
        final updated = RecipeProgress(
          servings: _servings ?? base.servings,
          checkedIngredientIds:
              (_checkedIngredientIds ?? base.checkedIngredientIds.toSet())
                  .toList(),
          currentStepId: base.currentStepId,
        );
        await ref
            .read(recipeRepositoryProvider)
            .putProgress(widget.recipeId, updated);
      }
    } catch (error, stackTrace) {
      _progressDirty = true;
      _reportError(error, stackTrace, 'Saving recipe progress');
      if (mounted) setState(() => _progressSaveFailed = true);
    } finally {
      _savingProgress = false;
    }
  }

  Future<Recipe?> _patchRecipe(Recipe recipe, JsonMap patch) async {
    setState(() => _savingMutation = true);
    try {
      final updated = await ref
          .read(recipeRepositoryProvider)
          .patchRecipe(recipe.id, patch);
      if (!mounted) return updated;
      setState(() {
        _recipeOverride = updated;
        _scaledQuantities = null;
      });
      return updated;
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Updating recipe');
      if (mounted) await _showActionError();
      return null;
    } finally {
      if (mounted) setState(() => _savingMutation = false);
    }
  }

  Future<void> _editTitle(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
  ) async {
    final localeCode = ref.read(localeProvider).languageCode;
    final controller = TextEditingController(
      text: _localized(recipe.title, localeCode),
    );
    final title = await _showTextDialog(
      context,
      strings,
      title: strings.editRecipeTitle,
      label: strings.recipeTitleLabel,
      controller: controller,
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty || !mounted) return;

    final localizedTitle = LocalizedText(
      en: localeCode == 'en' ? title.trim() : recipe.title.en,
      hi: localeCode == 'hi' ? title.trim() : recipe.title.hi,
    );
    await _patchRecipe(recipe, {'title': localizedTitle.toJson()});
  }

  Future<void> _editBaseline(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
    RecipeProgress progress,
  ) async {
    final servings = await _showIntegerDialog(
      context,
      strings,
      initialValue: recipe.baseServings,
      title: strings.editBaseline,
      label: strings.servingsLabel,
    );
    if (servings == null || !mounted) return;
    final updated = await _patchRecipe(recipe, {'base_servings': servings});
    if (updated != null && mounted) {
      await _scaleTo(updated, progress, _servings ?? progress.servings);
    }
  }

  Future<void> _editServings(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
    RecipeProgress progress,
    int currentServings,
  ) async {
    final servings = await _showIntegerDialog(
      context,
      strings,
      initialValue: currentServings,
      title: strings.customServings,
      label: strings.servingsLabel,
    );
    if (servings != null && mounted) {
      await _scaleTo(recipe, progress, servings);
    }
  }

  Future<String?> _showTextDialog(
    BuildContext context,
    AppLocalizations strings, {
    required String title,
    required String label,
    required TextEditingController controller,
  }) {
    var errorText = '';
    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: StickerCard(
            backgroundColor: OB.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: OB.black),
                ),
                const SizedBox(height: 12),
                BowlyInput(
                  controller: controller,
                  hintText: label,
                  errorText: errorText.isEmpty ? null : errorText,
                  onChanged: (_) {
                    if (errorText.isNotEmpty) {
                      setDialogState(() => errorText = '');
                    }
                  },
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    BowlyButton(
                      label: strings.cancel,
                      variant: BowlyButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    BowlyButton(
                      label: strings.save,
                      onPressed: () {
                        if (controller.text.trim().isEmpty) {
                          setDialogState(
                            () => errorText = strings.requiredField,
                          );
                          return;
                        }
                        Navigator.of(context).pop(controller.text);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<int?> _showIntegerDialog(
    BuildContext context,
    AppLocalizations strings, {
    required int initialValue,
    required String title,
    required String label,
  }) {
    final controller = TextEditingController(text: '$initialValue');
    var errorText = '';

    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: StickerCard(
            backgroundColor: OB.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: OB.black),
                ),
                const SizedBox(height: 12),
                BowlyInput(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  hintText: label,
                  errorText: errorText.isEmpty ? null : errorText,
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    BowlyButton(
                      label: strings.cancel,
                      variant: BowlyButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    BowlyButton(
                      label: strings.save,
                      onPressed: () {
                        final value = int.tryParse(controller.text.trim());
                        if (value == null || value < 1) {
                          setDialogState(
                            () => errorText = strings.invalidServings,
                          );
                          return;
                        }
                        Navigator.of(context).pop(value);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  Future<_IngredientEdit?> _showIngredientSheet(
    BuildContext context,
    AppLocalizations strings,
    Ingredient ingredient,
    String languageCode,
  ) {
    final amountController = TextEditingController(
      text: ingredient.quantity.value?.toString() ?? '',
    );
    final noteController = TextEditingController(
      text: _localized(ingredient.note, languageCode),
    );
    var selectedUnit = ingredient.quantity.unit;
    var errorText = '';

    return showModalBottomSheet<_IngredientEdit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: OB.sand,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(OB.radiusCard),
        ),
        side: const BorderSide(color: OB.black, width: OB.outline),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: StickerCard(
              backgroundColor: OB.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.editIngredient,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: OB.black),
                  ),
                  const SizedBox(height: 12),
                  BowlyInput(
                    controller: amountController,
                    hintText: strings.quantityLabel,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    errorText: errorText.isEmpty ? null : errorText,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: OB.white,
                      border: Border.all(color: OB.black, width: OB.outline),
                      borderRadius: BorderRadius.circular(OB.radiusInput),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<model.Unit>(
                        value: selectedUnit,
                        isExpanded: true,
                        items: model.Unit.values
                            .map(
                              (unit) => DropdownMenuItem(
                                value: unit,
                                child: Text(_unitLabel(unit, strings)),
                              ),
                            )
                            .toList(),
                        onChanged: (unit) {
                          if (unit != null) {
                            setSheetState(() => selectedUnit = unit);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  BowlyInput(
                    controller: noteController,
                    hintText: strings.ingredientNote,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      BowlyButton(
                        label: strings.cancel,
                        variant: BowlyButtonVariant.ghost,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      BowlyButton(
                        label: strings.save,
                        onPressed: () {
                          final input = amountController.text.trim();
                          final amount = input.isEmpty
                              ? null
                              : num.tryParse(input);
                          if (input.isNotEmpty &&
                              (amount == null || amount < 0)) {
                            setSheetState(
                              () => errorText = strings.invalidQuantity,
                            );
                            return;
                          }
                          Navigator.of(context).pop(
                            _IngredientEdit(
                              value: amount,
                              unit: selectedUnit,
                              note: noteController.text.trim(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      amountController.dispose();
      noteController.dispose();
    });
  }

  Future<void> _editIngredient(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
    Ingredient ingredient,
    String languageCode,
    RecipeProgress progress,
  ) async {
    final result = await _showIngredientSheet(
      context,
      strings,
      ingredient,
      languageCode,
    );
    if (result == null || !mounted) return;

    final oldQualifier = ingredient.quantity.qualifier;
    final qualifier = result.value == null
        ? (oldQualifier == model.Qualifier.vague ||
                  oldQualifier == model.Qualifier.missing
              ? oldQualifier
              : model.Qualifier.missing)
        : oldQualifier == model.Qualifier.approx
        ? model.Qualifier.approx
        : model.Qualifier.exact;
    final updatedQuantity = Quantity(
      value: result.value,
      unit: result.unit,
      qualifier: qualifier,
      source: model.QuantitySource.user,
    );
    final oldNote = ingredient.note;
    final updatedNote = LocalizedText(
      en: languageCode == 'en' ? result.note : oldNote?.en,
      hi: languageCode == 'hi' ? result.note : oldNote?.hi,
    );
    final updated = await _patchRecipe(recipe, {
      'ingredients': [
        {
          'id': ingredient.id,
          'quantity': updatedQuantity.toJson(),
          'note': updatedNote.toJson(),
        },
      ],
    });
    if (updated != null && mounted) {
      await _scaleTo(updated, progress, _servings ?? progress.servings);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: StickerCard(
          backgroundColor: OB.coralTint,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.deleteRecipeConfirmTitle,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: OB.black),
              ),
              const SizedBox(height: 8),
              Text(
                strings.deleteRecipeConfirmMessage,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: OB.black),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  BowlyButton(
                    label: strings.cancel,
                    variant: BowlyButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  BowlyButton(
                    label: strings.deleteRecipe,
                    variant: BowlyButtonVariant.accent,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _savingMutation = true);
    try {
      await ref.read(recipeRepositoryProvider).deleteRecipe(recipe.id);
      ref.invalidate(homeRecipesProvider);
      if (context.mounted) context.go('/home');
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Deleting recipe');
      if (mounted) await _showActionError();
    } finally {
      if (mounted) setState(() => _savingMutation = false);
    }
  }

  Future<void> _showActionError() {
    final strings = AppLocalizations.of(context)!;
    return BowlyDialog.show<void>(
      context: context,
      variant: BowlyFeedbackVariant.error,
      title: strings.recipeActionFailedTitle,
      message: strings.recipeActionFailedMessage,
    );
  }

  void _scheduleTranslation(Recipe recipe) {
    if (_translationScheduled) return;
    _translationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _translationScheduled = false;
      if (mounted &&
          ref.read(localeProvider).languageCode == 'hi' &&
          _hasMissingHindi(_recipeOverride ?? recipe) &&
          !_translationRunning &&
          !_translationFailed) {
        _startTranslation(_recipeOverride ?? recipe);
      }
    });
  }

  void _retryTranslation(Recipe recipe) {
    if (_translationRunning) return;
    setState(() => _translationFailed = false);
    _startTranslation(recipe);
  }

  void _startTranslation(Recipe recipe) {
    setState(() {
      _translationRunning = true;
      _translationFailed = false;
    });
    final attempt = ++_translationAttempt;
    unawaited(_translate(recipe, attempt));
  }

  Future<void> _translate(Recipe recipe, int attempt) async {
    try {
      final translated = await ref
          .read(recipeRepositoryProvider)
          .translate(recipe.id, targetLanguage: 'hi')
          .timeout(const Duration(seconds: 15));
      if (!mounted || attempt != _translationAttempt) return;
      setState(() {
        _recipeOverride = translated;
        _translationRunning = false;
        _translationFailed = _hasMissingHindi(translated);
      });
    } on TimeoutException catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Translating recipe');
      if (mounted && attempt == _translationAttempt) {
        setState(() {
          _translationRunning = false;
          _translationFailed = true;
        });
      }
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Translating recipe');
      if (mounted && attempt == _translationAttempt) {
        setState(() {
          _translationRunning = false;
          _translationFailed = true;
        });
      }
    }
  }

  bool _hasMissingHindi(Recipe recipe) {
    bool missing(LocalizedText? text) => text != null && text.hi == null;

    return missing(recipe.title) ||
        missing(recipe.summary) ||
        recipe.ingredients.any(
          (ingredient) => missing(ingredient.name) || missing(ingredient.note),
        ) ||
        recipe.steps.any((step) => missing(step.text) || missing(step.cue)) ||
        recipe.uncertainties.any(
          (uncertainty) => missing(uncertainty.question),
        );
  }

  String _localized(LocalizedText? value, String languageCode) {
    if (value == null) return '';
    if (languageCode == 'hi') return value.hi ?? value.en ?? '';
    return value.en ?? value.hi ?? '';
  }

  String _unitLabel(model.Unit unit, AppLocalizations strings) =>
      switch (unit) {
        model.Unit.tsp => strings.unitTsp,
        model.Unit.tbsp => strings.unitTbsp,
        model.Unit.cup => strings.unitCup,
        model.Unit.ml => strings.unitMl,
        model.Unit.l => strings.unitL,
        model.Unit.g => strings.unitG,
        model.Unit.kg => strings.unitKg,
        model.Unit.piece => strings.unitPiece,
        model.Unit.pinch => strings.unitPinch,
        model.Unit.handful => strings.unitHandful,
        model.Unit.to_taste => strings.toTaste,
        model.Unit.other => strings.unitOther,
      };

  void _reportError(Object error, StackTrace stackTrace, String action) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'recipe detail',
        context: ErrorDescription(action),
      ),
    );
  }
}

class _IngredientEdit {
  const _IngredientEdit({
    required this.value,
    required this.unit,
    required this.note,
  });

  final num? value;
  final model.Unit unit;
  final String note;
}
