import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/assumed_badge.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_dialog.dart';
import '../../widgets/bowly_input.dart';
import '../../widgets/bowly_nav_bar.dart';
import '../../widgets/bowly_progress.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/chat_bubble.dart';
import '../../widgets/checklist_tile.dart';
import '../../widgets/cue_sticker.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/quantity_text.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/servings_stepper.dart';
import '../../widgets/stage_progress.dart';
import '../../widgets/sticker_card.dart';
import '../../widgets/uncertainty_card.dart';
import '../../widgets/vague_badge.dart';

class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  final _customAmountController = TextEditingController();
  final _mismatchAmountController = TextEditingController();
  final _galleryInputController = TextEditingController();
  final _galleryErrorController = TextEditingController();
  double _textScale = 1;
  int _servings = 4;
  int _selectedChip = 0;
  bool _carrotsChecked = false;
  String? _lastAction;
  String? _selectedOptionId = 'half';
  String? _selectedMismatchOptionId = 'audio';

  @override
  void dispose() {
    _customAmountController.dispose();
    _mismatchAmountController.dispose();
    _galleryInputController.dispose();
    _galleryErrorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final strings = AppLocalizations.of(context)!;
    final mediaQuery = MediaQuery.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: OB.sand,
        foregroundColor: OB.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: strings.backLabel,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          strings.galleryTitle,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: OB.black),
        ),
      ),
      body: MediaQuery(
        data: mediaQuery.copyWith(textScaler: TextScaler.linear(_textScale)),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LangToggle(
                    locale: locale,
                    onChanged: ref.read(localeProvider.notifier).setLanguage,
                  ),
                  Text(
                    '${_textScale.toStringAsFixed(1)}×',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: OB.black),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                strings.galleryTextScale,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: OB.black),
              ),
              SizedBox(
                height: 48,
                child: Slider(
                  value: _textScale,
                  min: 1,
                  max: 1.3,
                  divisions: 3,
                  activeColor: OB.lagoon,
                  inactiveColor: OB.white,
                  thumbColor: OB.sunshine,
                  onChanged: (value) => setState(() => _textScale = value),
                ),
              ),
              _section(
                context,
                strings.galleryButtons,
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    BowlyButton(
                      label: strings.galleryPrimary,
                      onPressed: () => _recordAction(strings.galleryPrimary),
                    ),
                    BowlyButton(
                      label: strings.gallerySecondary,
                      variant: BowlyButtonVariant.secondary,
                      onPressed: () => _recordAction(strings.gallerySecondary),
                    ),
                    BowlyButton(
                      label: strings.galleryAccent,
                      variant: BowlyButtonVariant.accent,
                      onPressed: () => _recordAction(strings.galleryAccent),
                    ),
                    BowlyButton(
                      label: strings.galleryGhost,
                      variant: BowlyButtonVariant.ghost,
                      onPressed: () => _recordAction(strings.galleryGhost),
                    ),
                    BowlyButton(
                      label: strings.galleryDisabled,
                      onPressed: null,
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryCards,
                Column(
                  children: [
                    StickerCard(
                      child: Text(
                        strings.galleryCardLabel,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: OB.black),
                      ),
                    ),
                    const SizedBox(height: 16),
                    StickerCard(
                      backgroundColor: OB.lagoonTint,
                      tiltDegrees: 1.2,
                      child: Text(
                        strings.galleryCardLabel,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: OB.black),
                      ),
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryChips,
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PopChip(
                      label: strings.galleryUnselected,
                      selected: _selectedChip == 0,
                      onSelected: (_) => setState(() => _selectedChip = 0),
                    ),
                    PopChip(
                      label: strings.gallerySelected,
                      selected: _selectedChip == 1,
                      onSelected: (_) => setState(() => _selectedChip = 1),
                    ),
                    PopChip(
                      label: strings.galleryDisabled,
                      selected: false,
                      onSelected: null,
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryInputs,
                Column(
                  children: [
                    BowlyInput(
                      controller: _galleryInputController,
                      hintText: strings.galleryInputHint,
                    ),
                    const SizedBox(height: 20),
                    BowlyInput(
                      controller: _galleryErrorController,
                      hintText: strings.galleryInputHint,
                      errorText: strings.galleryInputError,
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryProgress,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BowlyProgress(progressPercent: 65),
                    const SizedBox(height: 20),
                    StageProgress.bar(
                      stageLabel: strings.galleryStage,
                      progressPercent: 65,
                    ),
                    const SizedBox(height: 20),
                    const StageProgress.dots(completed: 2, total: 4),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryFeedback,
                Column(
                  children: [
                    for (final variant in BowlyFeedbackVariant.values) ...[
                      BowlyToast(
                        variant: variant,
                        message: strings.galleryToastMessage,
                      ),
                      const SizedBox(height: 12),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final variant in BowlyFeedbackVariant.values)
                          BowlyButton(
                            label: variant.label(strings),
                            variant: BowlyButtonVariant.ghost,
                            onPressed: () => unawaited(
                              BowlyDialog.show<void>(
                                context: context,
                                variant: variant,
                                title: variant.label(strings),
                                message: strings.galleryDialogMessage,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryNavigation,
                BowlyNavBar(
                  onMyBowl: () => context.go('/'),
                  onAdd: () => _recordAction(strings.navAdd),
                  onSettings: () => _recordAction(strings.navSettings),
                ),
              ),
              _section(
                context,
                strings.galleryQuantities,
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const QuantityText(
                      value: 0.5,
                      unit: QuantityUnit.cup,
                      qualifier: QuantityQualifier.exact,
                    ),
                    const QuantityText(
                      value: 0.75,
                      unit: QuantityUnit.tbsp,
                      qualifier: QuantityQualifier.approx,
                    ),
                    const QuantityText(
                      value: null,
                      unit: QuantityUnit.toTaste,
                      qualifier: QuantityQualifier.vague,
                    ),
                    const VagueBadge(),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryBadges,
                AssumedBadge(
                  onEditBaseline: () =>
                      _recordAction(strings.galleryEditApplied),
                ),
              ),
              _section(
                context,
                strings.galleryServings,
                ServingsStepper(
                  servings: _servings,
                  onChanged: (value) => setState(() => _servings = value),
                ),
              ),
              _section(
                context,
                strings.galleryChecklist,
                Column(
                  children: [
                    ChecklistTile(
                      name: strings.galleryCarrots,
                      quantity: const QuantityText(
                        value: 1,
                        unit: QuantityUnit.kg,
                        qualifier: QuantityQualifier.exact,
                      ),
                      completed: _carrotsChecked,
                      onCompletedChanged: (value) =>
                          setState(() => _carrotsChecked = value),
                      onEdit: () => _recordAction(strings.galleryEditApplied),
                    ),
                    const SizedBox(height: 16),
                    ChecklistTile(
                      name: strings.galleryMilk,
                      quantity: const QuantityText(
                        value: 1,
                        unit: QuantityUnit.l,
                        qualifier: QuantityQualifier.exact,
                      ),
                      completed: true,
                      onCompletedChanged: (_) {},
                      onEdit: () => _recordAction(strings.galleryEditApplied),
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryCues,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CueSticker(
                      cue: {
                        'en': strings.galleryCueVisual,
                        'hi': strings.galleryCueVisual,
                      },
                      cueType: CueType.visual,
                    ),
                    const SizedBox(height: 12),
                    CueSticker(
                      cue: {
                        'en': strings.galleryCueTime,
                        'hi': strings.galleryCueTime,
                      },
                      cueType: CueType.time,
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryRecipes,
                Column(
                  children: [
                    for (final status in RecipeStatus.values) ...[
                      RecipeCard(
                        title: {
                          'en': strings.galleryRecipeTitle,
                          'hi': strings.galleryRecipeTitle,
                        },
                        status: status,
                        thumbnail: const Text('🥕'),
                        tintIndex: status.index,
                        tiltDegrees: status.index.isEven ? 1 : -1,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryEmptyState,
                SizedBox(
                  height: 360,
                  child: EmptyState(
                    illustration: const Text(
                      '🥣',
                      style: TextStyle(fontSize: 64),
                    ),
                    headline: strings.galleryEmptyHeadline,
                    actionLabel: strings.galleryEmptyAction,
                    onAction: () => _recordAction(strings.gallerySaved),
                  ),
                ),
              ),
              _section(
                context,
                strings.galleryUncertainty,
                Column(
                  children: [
                    UncertaintyCard(
                      type: UncertaintyType.vagueQuantity,
                      question: strings.galleryUncertaintyQuestion,
                      options: [
                        (id: 'half', label: strings.galleryOptionHalfCup),
                        (
                          id: 'threeQuarter',
                          label: strings.galleryOptionThreeQuarterCup,
                        ),
                        (id: 'taste', label: strings.galleryOptionTaste),
                      ],
                      amountController: _customAmountController,
                      selectedOptionId: _selectedOptionId,
                      evidenceTimestampS: 92.4,
                      onOptionSelected: (id) =>
                          setState(() => _selectedOptionId = id),
                      onPlayEvidence: () => _recordAction(strings.playEvidence),
                      onSkip: () => _recordAction(strings.skip),
                      onCustomSubmitted: (amount, unit) => _recordAction(
                        '$amount ${unit.localizedLabel(strings)}',
                      ),
                    ),
                    const SizedBox(height: 20),
                    UncertaintyCard(
                      type: UncertaintyType.audioVideoMismatch,
                      question: strings.galleryMismatchQuestion,
                      options: [
                        (id: 'audio', label: strings.galleryMismatchAudio),
                        (id: 'video', label: strings.galleryMismatchVideo),
                      ],
                      amountController: _mismatchAmountController,
                      selectedOptionId: _selectedMismatchOptionId,
                      evidenceTimestampS: 92.4,
                      frameThumbnail: Container(
                        color: OB.seaTint,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.play_circle_outline_rounded,
                          size: 40,
                          color: OB.black,
                        ),
                      ),
                      onOptionSelected: (id) =>
                          setState(() => _selectedMismatchOptionId = id),
                      onPlayEvidence: () => _recordAction(strings.playEvidence),
                      onSkip: () => _recordAction(strings.skip),
                      onCustomSubmitted: (amount, unit) => _recordAction(
                        '$amount ${unit.localizedLabel(strings)}',
                      ),
                    ),
                  ],
                ),
              ),
              _section(
                context,
                strings.galleryChat,
                Column(
                  children: [
                    ChatBubble(
                      role: ChatBubbleRole.user,
                      text: strings.galleryChatUser,
                    ),
                    const SizedBox(height: 16),
                    ChatBubble(
                      role: ChatBubbleRole.assistant,
                      text: strings.galleryChatBowly,
                    ),
                  ],
                ),
              ),
              if (_lastAction != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Text(
                    _lastAction!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: OB.black),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: OB.black),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  void _recordAction(String action) {
    setState(() => _lastAction = action);
  }
}
