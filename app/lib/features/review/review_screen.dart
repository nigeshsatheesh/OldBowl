import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart' hide Step;

import '../../data/models/enums.dart' as model;
import '../../data/models/models.dart' hide UncertaintyType;
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/quantity_text.dart';
import '../../widgets/stage_progress.dart';
import '../../widgets/uncertainty_card.dart';

final reviewRecipeProvider = FutureProvider.autoDispose.family<Recipe, String>((
  ref,
  id,
) {
  return ref.watch(recipeRepositoryProvider).getRecipe(id);
});

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({required this.recipeId, super.key});

  final String recipeId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen>
    with SingleTickerProviderStateMixin {
  final _amountController = TextEditingController();
  late final AnimationController _confettiController;
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _audioStateSubscription;
  StreamSubscription<Duration>? _audioPositionSubscription;
  String? _audioSource;
  Duration? _segmentEnd;
  String? _selectedOptionId;
  final Map<String, QuantityUnit> _unitsByUncertainty = {};
  final Map<String, Future<String?>> _frameUrlFutures = {};
  Recipe? _recipeOverride;
  String? _actionError;
  String? _amountError;
  bool _saving = false;
  bool _audioPlaying = false;
  bool _customAmountSelected = false;
  bool _confettiStarted = false;

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _confettiController.dispose();
    unawaited(_audioStateSubscription?.cancel());
    unawaited(_audioPositionSubscription?.cancel());
    unawaited(_audioPlayer?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final recipeAsync = ref.watch(reviewRecipeProvider(widget.recipeId));

    return Scaffold(
      body: SafeArea(
        child: recipeAsync.when(
          loading: () => Column(
            children: [
              _topBar(context, strings, locale),
              const Expanded(child: Center(child: CircularProgressIndicator())),
            ],
          ),
          error: (error, stackTrace) => Column(
            children: [
              _topBar(context, strings, locale),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        strings.recipeLoadFailed,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(color: OB.black),
                      ),
                      const SizedBox(height: 20),
                      BowlyButton(
                        label: strings.retry,
                        onPressed: () => ref.invalidate(
                          reviewRecipeProvider(widget.recipeId),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          data: (loadedRecipe) {
            final recipe = _recipeOverride?.id == widget.recipeId
                ? _recipeOverride!
                : loadedRecipe;
            final openItems = recipe.uncertainties
                .where((item) => item.state == model.UncertaintyState.open)
                .toList();
            final current = openItems.isEmpty ? null : openItems.first;
            final currentIndex = current == null
                ? recipe.uncertainties.length
                : recipe.uncertainties.indexOf(current);

            if (current == null) _startConfettiIfAllowed();

            return Stack(
              children: [
                Column(
                  children: [
                    _topBar(context, strings, locale),
                    if (current != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: StageProgress.dots(
                          completed: currentIndex,
                          total: recipe.uncertainties.length,
                        ),
                      ),
                    Expanded(
                      child: current == null
                          ? _readyMessage(context, strings)
                          : _reviewCard(
                              context,
                              strings,
                              locale.languageCode,
                              recipe,
                              current,
                            ),
                    ),
                    if (current != null)
                      _actionBar(context, strings, recipe, current),
                    if (current == null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        child: SizedBox(
                          width: double.infinity,
                          child: BowlyButton(
                            label: strings.reviewDone,
                            onPressed: () => context.go('/recipe/${recipe.id}'),
                          ),
                        ),
                      ),
                  ],
                ),
                if (current == null &&
                    !MediaQuery.of(context).disableAnimations)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _confettiController,
                        builder: (context, child) => CustomPaint(
                          painter: _ReviewConfettiPainter(
                            progress: _confettiController.value,
                          ),
                        ),
                      ),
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
    Locale locale,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: OB.white,
              shape: BoxShape.circle,
              border: Border.all(color: OB.black, width: OB.outline),
              boxShadow: const [OB.buttonShadow],
            ),
            child: IconButton(
              tooltip: strings.backLabel,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
              icon: const Icon(Icons.arrow_back_rounded, color: OB.black),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.reviewTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: OB.black),
            ),
          ),
          const SizedBox(width: 8),
          LangToggle(
            locale: locale,
            onChanged: ref.read(localeProvider.notifier).setLanguage,
          ),
        ],
      ),
    );
  }

  Widget _reviewCard(
    BuildContext context,
    AppLocalizations strings,
    String languageCode,
    Recipe recipe,
    Uncertainty uncertainty,
  ) {
    final segment = _evidenceSegment(recipe, uncertainty);
    final snippet = segment == null
        ? strings.reviewEvidenceUnavailable
        : _localized(segment.translations, languageCode) ?? segment.text;
    final media = recipe.media;
    final hasAudio =
        media?.cleanAudioS3Key != null || media?.audioS3Key != null;
    final canPlay =
        !useMock && hasAudio && uncertainty.evidence?.timestampS != null;
    final targetIngredient = recipe.ingredients
        .where((ingredient) => ingredient.id == uncertainty.target.id)
        .firstOrNull;
    final isMismatch =
        uncertainty.type == model.UncertaintyType.audio_video_mismatch;
    final mismatchOptions = isMismatch ? _mismatchOptions(uncertainty) : null;
    final videoFrame = isMismatch
        ? _frameForUncertainty(recipe, uncertainty)
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_actionError != null) ...[
            BowlyToast(
              variant: BowlyFeedbackVariant.error,
              message: _actionError!,
            ),
            const SizedBox(height: 12),
          ],
          UncertaintyCard(
            type: _cardType(uncertainty.type),
            headerLabel: strings.reviewNeedsInput,
            question: isMismatch
                ? _mismatchQuestion(
                    strings,
                    languageCode,
                    targetIngredient,
                    mismatchOptions!,
                  )
                : _localized(uncertainty.question, languageCode) ??
                      uncertainty.question.en ??
                      '',
            options: isMismatch
                ? _mismatchOptionChoices(strings, mismatchOptions!)
                : uncertainty.options
                      .map(
                        (option) => (
                          id: option.id,
                          label:
                              _localized(option.label, languageCode) ??
                              option.label.en ??
                              '',
                        ),
                      )
                      .toList(),
            amountController: _amountController,
            selectedOptionId: _selectedOptionId,
            customChoiceLabel: isMismatch ? strings.reviewMismatchMyOwn : null,
            customChoiceSelected: _customAmountSelected,
            amountErrorText: _amountError,
            evidenceTimestampS: uncertainty.evidence?.timestampS,
            evidenceSnippet: snippet,
            disabledEvidenceNote: canPlay
                ? null
                : useMock
                ? strings.mockAudioUnavailable
                : strings.audioUnavailable,
            evidencePlaying: _audioPlaying,
            frameThumbnail: isMismatch
                ? _videoFrameThumbnail(recipe, videoFrame, strings)
                : null,
            frameTimestampS: videoFrame?.tS ?? uncertainty.evidence?.frameTS,
            initialUnit:
                _unitsByUncertainty[uncertainty.id] ??
                _quantityUnit(targetIngredient?.quantity.unit),
            onOptionSelected: (id) {
              setState(() {
                _selectedOptionId = id;
                _customAmountSelected = false;
                _amountController.clear();
                _amountError = null;
              });
            },
            onCustomChoiceSelected: isMismatch
                ? () => setState(() {
                    _selectedOptionId = null;
                    _customAmountSelected = true;
                    _amountError = null;
                  })
                : null,
            onPlayEvidence: canPlay
                ? () => unawaited(_playEvidence(recipe, uncertainty))
                : null,
            onSkip: () => _saveResolution(
              recipe,
              uncertainty,
              action: 'skip',
              strings: strings,
            ),
            onCustomAmountChanged: (value) {
              setState(() {
                _selectedOptionId = null;
                _customAmountSelected = true;
                final amount = num.tryParse(value.trim());
                _amountError =
                    value.trim().isNotEmpty && (amount == null || amount <= 0)
                    ? strings.invalidQuantity
                    : null;
              });
            },
            onUnitChanged: (unit) => _unitsByUncertainty[uncertainty.id] = unit,
            showSkipButton: false,
            key: ValueKey(uncertainty.id),
          ),
        ],
      ),
    );
  }

  Widget _actionBar(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
    Uncertainty uncertainty,
  ) {
    final amount = num.tryParse(_amountController.text.trim());
    final canSubmit =
        !_saving &&
        (_selectedOptionId != null ||
            (amount != null &&
                amount > 0 &&
                (uncertainty.type !=
                        model.UncertaintyType.audio_video_mismatch ||
                    _customAmountSelected)));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: BowlyButton(
              key: const ValueKey('review-skip'),
              label: strings.skip,
              variant: BowlyButtonVariant.ghost,
              onPressed: _saving
                  ? null
                  : () => _saveResolution(
                      recipe,
                      uncertainty,
                      action: 'skip',
                      strings: strings,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: BowlyButton(
              key: const ValueKey('review-save-next'),
              label: strings.reviewSaveNext,
              onPressed: canSubmit
                  ? () {
                      if (_selectedOptionId != null) {
                        _saveResolution(
                          recipe,
                          uncertainty,
                          action: 'resolve',
                          optionId: _selectedOptionId,
                          strings: strings,
                        );
                      } else {
                        _saveResolution(
                          recipe,
                          uncertainty,
                          action: 'resolve',
                          custom: Quantity(
                            value: amount,
                            unit: _modelUnit(
                              _unitsByUncertainty[uncertainty.id] ??
                                  _unitForTarget(recipe, uncertainty),
                            ),
                          ),
                          strings: strings,
                        );
                      }
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _readyMessage(BuildContext context, AppLocalizations strings) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.celebration_rounded, size: 56, color: OB.black),
            const SizedBox(height: 12),
            Text(
              strings.recipeReady,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: OB.black),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveResolution(
    Recipe recipe,
    Uncertainty uncertainty, {
    required String action,
    required AppLocalizations strings,
    String? optionId,
    Quantity? custom,
  }) async {
    if (_saving) return;
    if (action == 'resolve' && optionId == null && custom == null) {
      setState(() => _amountError = strings.invalidQuantity);
      return;
    }

    setState(() {
      _saving = true;
      _actionError = null;
      _amountError = null;
    });
    try {
      final updated = await ref
          .read(recipeRepositoryProvider)
          .resolveUncertainty(
            recipe.id,
            uncertainty.id,
            action: action,
            optionId: optionId,
            custom: custom,
          );
      if (!mounted) return;
      setState(() {
        _recipeOverride = updated;
        _selectedOptionId = null;
        _customAmountSelected = false;
        _amountController.clear();
        _saving = false;
      });
      if (updated.uncertainties.every(
        (item) => item.state != model.UncertaintyState.open,
      )) {
        _startConfettiIfAllowed();
      }
    } catch (error, stackTrace) {
      debugPrint('Saving uncertainty resolution failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _actionError = strings.recipeActionFailedMessage;
      });
    }
  }

  Future<void> _playEvidence(Recipe recipe, Uncertainty uncertainty) async {
    final timestamp = uncertainty.evidence?.timestampS;
    if (timestamp == null) return;
    try {
      final player = await _loadAudioPlayer(recipe);
      if (player.playing) {
        await player.pause();
        return;
      }
      await player.seek(Duration(milliseconds: (timestamp * 1000).round()));
      final segment = _evidenceSegment(recipe, uncertainty);
      _segmentEnd = segment == null
          ? null
          : Duration(milliseconds: (segment.endS * 1000).round());
      await player.play();
    } catch (error, stackTrace) {
      debugPrint('Playing uncertainty evidence failed: $error\n$stackTrace');
      if (mounted) {
        setState(
          () => _actionError = AppLocalizations.of(context)!.reviewAudioFailed,
        );
      }
    }
  }

  Future<AudioPlayer> _loadAudioPlayer(Recipe recipe) async {
    final cleanAudioKey = recipe.media?.cleanAudioS3Key;
    final key = cleanAudioKey ?? recipe.media?.audioS3Key;
    if (key == null || useMock) {
      throw StateError('No playable audio source is available.');
    }
    final url = await ref
        .read(recipeRepositoryProvider)
        .getMediaUrl(
          recipe.id,
          type: cleanAudioKey == null ? 'audio' : 'clean_audio',
          key: key,
        );
    if (url == null) {
      throw StateError('The recording has no playable media URL.');
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      throw FormatException('The media URL is not an absolute HTTP URL.', url);
    }
    if (_audioPlayer != null && _audioSource == url) return _audioPlayer!;

    await _audioPositionSubscription?.cancel();
    await _audioStateSubscription?.cancel();
    await _audioPlayer?.dispose();
    final player = AudioPlayer();
    _audioPlayer = player;
    _audioPositionSubscription = player.positionStream.listen((position) {
      final end = _segmentEnd;
      if (end != null && position >= end && player.playing) {
        _segmentEnd = null;
        unawaited(player.pause());
      }
    });
    _audioStateSubscription = player.playerStateStream.listen((state) {
      if (mounted && _audioPlaying != state.playing) {
        setState(() => _audioPlaying = state.playing);
      }
    });
    await player.setAudioSource(AudioSource.uri(uri));
    _audioSource = url;
    return player;
  }

  void _startConfettiIfAllowed() {
    if (_confettiStarted) return;
    _confettiStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || MediaQuery.of(context).disableAnimations) return;
      _confettiController.forward(from: 0);
    });
  }

  TranscriptSegment? _evidenceSegment(Recipe recipe, Uncertainty uncertainty) {
    final segmentId = uncertainty.evidence?.segmentId;
    if (segmentId == null) return null;
    for (final segment in recipe.transcript?.segments ?? const []) {
      if (segment.id == segmentId) return segment;
    }
    return null;
  }

  String? _localized(LocalizedText? text, String languageCode) =>
      languageCode == 'hi' ? text?.hi ?? text?.en : text?.en ?? text?.hi;

  UncertaintyType _cardType(model.UncertaintyType type) => switch (type) {
    model.UncertaintyType.missing_quantity => UncertaintyType.missingQuantity,
    model.UncertaintyType.vague_quantity => UncertaintyType.vagueQuantity,
    model.UncertaintyType.unclear_step => UncertaintyType.unclearStep,
    model.UncertaintyType.inconsistency => UncertaintyType.inconsistency,
    model.UncertaintyType.audio_video_mismatch =>
      UncertaintyType.audioVideoMismatch,
  };

  ({UncertaintyOption? audio, UncertaintyOption? video}) _mismatchOptions(
    Uncertainty uncertainty,
  ) {
    final audio =
        uncertainty.options
            .where((option) => option.source == model.QuantitySource.audio)
            .firstOrNull ??
        (uncertainty.options.isEmpty ? null : uncertainty.options.first);
    final video =
        uncertainty.options
            .where((option) => option.source == model.QuantitySource.video)
            .firstOrNull ??
        uncertainty.options
            .where((option) => option.id != audio?.id)
            .firstOrNull;
    return (audio: audio, video: video);
  }

  List<UncertaintyOptionChoice> _mismatchOptionChoices(
    AppLocalizations strings,
    ({UncertaintyOption? audio, UncertaintyOption? video}) options,
  ) => [
    if (options.audio != null)
      (
        id: options.audio!.id,
        label: strings.reviewMismatchAudioOption(
          _quantityLabel(options.audio!.value, strings),
        ),
      ),
    if (options.video != null)
      (
        id: options.video!.id,
        label: strings.reviewMismatchVideoOption(
          _quantityLabel(options.video!.value, strings),
        ),
      ),
  ];

  String _mismatchQuestion(
    AppLocalizations strings,
    String languageCode,
    Ingredient? ingredient,
    ({UncertaintyOption? audio, UncertaintyOption? video}) options,
  ) {
    final ingredientName = ingredient == null
        ? strings.reviewMismatchIngredientFallback
        : _localized(ingredient.name, languageCode) ??
              ingredient.name.en ??
              strings.reviewMismatchIngredientFallback;
    if (options.audio == null || options.video == null) {
      return strings.reviewMismatchFallbackQuestion(ingredientName);
    }

    final audioAmount = _quantityLabel(options.audio!.value, strings);
    final videoAmount = strings.approximateQuantity(
      _quantityLabel(options.video!.value, strings),
    );
    return strings.reviewMismatchQuestion(
      audioAmount,
      ingredientName,
      videoAmount,
    );
  }

  String _quantityLabel(Quantity quantity, AppLocalizations strings) {
    if (quantity.value == null) return strings.toTaste;
    final value = formatQuantityNumber(quantity.value!);
    return '$value ${_quantityUnit(quantity.unit).localizedLabel(strings)}';
  }

  Widget _videoFrameThumbnail(
    Recipe recipe,
    Frame? frame,
    AppLocalizations strings,
  ) {
    if (frame == null || useMock) {
      return _framePlaceholder(strings);
    }

    final cacheKey = '${recipe.id}:${frame.s3Key}';
    final future = _frameUrlFutures.putIfAbsent(
      cacheKey,
      () => ref
          .read(recipeRepositoryProvider)
          .getMediaUrl(recipe.id, type: 'frame', key: frame.s3Key),
    );
    return FutureBuilder<String?>(
      future: future,
      builder: (context, snapshot) {
        final url = snapshot.data;
        if (snapshot.hasError || url == null) {
          return _framePlaceholder(strings);
        }
        final uri = Uri.tryParse(url);
        if (uri == null ||
            (uri.scheme != 'http' && uri.scheme != 'https') ||
            uri.host.isEmpty) {
          return _framePlaceholder(strings);
        }
        return Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _framePlaceholder(strings),
        );
      },
    );
  }

  Frame? _frameForUncertainty(Recipe recipe, Uncertainty uncertainty) {
    final frames = recipe.media?.frames ?? const <Frame>[];
    if (frames.isEmpty) return null;
    final evidenceTime =
        uncertainty.evidence?.frameTS ?? uncertainty.evidence?.timestampS;
    if (evidenceTime == null) return frames.first;
    return frames.reduce(
      (best, candidate) =>
          (candidate.tS - evidenceTime).abs() < (best.tS - evidenceTime).abs()
          ? candidate
          : best,
    );
  }

  Widget _framePlaceholder(AppLocalizations strings) => ColoredBox(
    color: OB.seaTint,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.movie_outlined, color: OB.black, size: 28),
          const SizedBox(height: 4),
          Text(
            strings.reviewFrameUnavailable,
            textAlign: TextAlign.center,
            style: const TextStyle(color: OB.black),
          ),
        ],
      ),
    ),
  );

  QuantityUnit _quantityUnit(model.Unit? unit) => switch (unit) {
    model.Unit.tsp => QuantityUnit.tsp,
    model.Unit.tbsp => QuantityUnit.tbsp,
    model.Unit.cup => QuantityUnit.cup,
    model.Unit.ml => QuantityUnit.ml,
    model.Unit.l => QuantityUnit.l,
    model.Unit.g => QuantityUnit.g,
    model.Unit.kg => QuantityUnit.kg,
    model.Unit.piece => QuantityUnit.piece,
    model.Unit.pinch => QuantityUnit.pinch,
    model.Unit.handful => QuantityUnit.handful,
    model.Unit.to_taste || model.Unit.other || null => QuantityUnit.cup,
  };

  QuantityUnit _unitForTarget(Recipe recipe, Uncertainty uncertainty) =>
      _quantityUnit(
        recipe.ingredients
            .where((ingredient) => ingredient.id == uncertainty.target.id)
            .firstOrNull
            ?.quantity
            .unit,
      );

  model.Unit _modelUnit(QuantityUnit unit) => switch (unit) {
    QuantityUnit.tsp => model.Unit.tsp,
    QuantityUnit.tbsp => model.Unit.tbsp,
    QuantityUnit.cup => model.Unit.cup,
    QuantityUnit.ml => model.Unit.ml,
    QuantityUnit.l => model.Unit.l,
    QuantityUnit.g => model.Unit.g,
    QuantityUnit.kg => model.Unit.kg,
    QuantityUnit.piece => model.Unit.piece,
    QuantityUnit.pinch => model.Unit.pinch,
    QuantityUnit.handful => model.Unit.handful,
    QuantityUnit.toTaste => model.Unit.to_taste,
    QuantityUnit.other => model.Unit.other,
  };
}

class _ReviewConfettiPainter extends CustomPainter {
  const _ReviewConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [OB.sunshine, OB.lagoon, OB.coral];
    for (var index = 0; index < 36; index++) {
      final column = (index * 37 % 101) / 100;
      final startY = -20.0 - (index % 6) * 26;
      final x =
          size.width * column + math.sin(progress * math.pi * 2 + index) * 18;
      final y = startY + progress * (size.height + 80);
      if (y < -12 || y > size.height + 12) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * math.pi * 4 + index);
      final paint = Paint()..color = colors[index % colors.length];
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: index.isEven ? 8 : 5,
          height: index.isEven ? 12 : 8,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ReviewConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
