import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/models/models.dart';
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/checklist_tile.dart';
import '../../widgets/cue_sticker.dart' as cue_widget;
import '../../widgets/pop_chip.dart';
import '../../widgets/quantity_text.dart';
import '../../widgets/sticker_card.dart';

class CookModeScreen extends ConsumerStatefulWidget {
  const CookModeScreen({required this.recipeId, this.stepId, super.key});

  final String recipeId;
  final String? stepId;

  @override
  ConsumerState<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends ConsumerState<CookModeScreen> {
  Recipe? _recipe;
  RecipeProgress? _progress;
  Map<String, Quantity> _scaledQuantities = const {};
  int _currentStepIndex = 0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  AudioPlayer? _audioPlayer;
  VideoPlayerController? _videoPlayer;
  StreamSubscription<Duration>? _audioPositionSubscription;
  StreamSubscription<Duration?>? _audioDurationSubscription;
  StreamSubscription<PlayerState>? _audioStateSubscription;
  Timer? _demoTimer;
  Timer? _progressTimer;
  Duration? _segmentEnd;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _playbackFailed = false;
  bool _isPlaying = false;
  bool _captionsEnabled = true;
  bool _isDemoPlayback = false;
  bool _progressDirty = false;
  Future<void>? _progressSave;
  bool _progressSaveFailed = false;
  bool _wakeLockFailed = false;
  bool _allowPop = false;
  bool _isExiting = false;
  late final Future<void> _wakeLockOperation;

  @override
  void initState() {
    super.initState();
    _wakeLockOperation = _enableWakeLock();
    unawaited(_load());
  }

  @override
  void dispose() {
    _demoTimer?.cancel();
    _progressTimer?.cancel();
    if (_progressDirty) {
      unawaited(_flushProgress(notify: false).then((_) {}));
    }
    unawaited(_disableWakeLock());
    unawaited(_audioPositionSubscription?.cancel());
    unawaited(_audioDurationSubscription?.cancel());
    unawaited(_audioStateSubscription?.cancel());
    unawaited(_audioPlayer?.dispose());
    final videoPlayer = _videoPlayer;
    if (videoPlayer != null) {
      videoPlayer.removeListener(_syncVideoState);
      unawaited(videoPlayer.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final recipe = _recipe;

    return PopScope<RecipeProgress>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_exit());
      },
      child: Scaffold(
        backgroundColor: OB.sand,
        body: SafeArea(
          child: Column(
            children: [
              _topBar(context, strings),
              if (_isLoading)
                Expanded(
                  child: Center(
                    child: Text(
                      strings.cookLoading,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: OB.black),
                    ),
                  ),
                )
              else if (_loadFailed || recipe == null)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BowlyToast(
                          variant: BowlyFeedbackVariant.error,
                          message: strings.cookLoadFailed,
                        ),
                        const SizedBox(height: 8),
                        BowlyButton(
                          label: strings.retry,
                          onPressed: () => unawaited(_load()),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    child: _cookContent(context, strings, locale.languageCode),
                  ),
                ),
              if (_progressSaveFailed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    children: [
                      BowlyToast(
                        variant: BowlyFeedbackVariant.error,
                        message: strings.cookProgressSaveFailed,
                      ),
                      const SizedBox(height: 4),
                      BowlyButton(
                        label: strings.retry,
                        onPressed: _scheduleProgressFlush,
                      ),
                    ],
                  ),
                ),
              if (!_isLoading && recipe != null)
                _drawerHandle(context, strings, recipe),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, AppLocalizations strings) {
    final totalSteps = _recipe?.steps.length ?? 0;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 12, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: strings.cookExit,
            onPressed: () => unawaited(_exit()),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            color: OB.black,
            icon: const Icon(Icons.close_rounded),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: PopChip(
                label: strings.routeCookTitle,
                selected: true,
                selectedColor: OB.coralTint,
                showSelectedIcon: false,
                onSelected: null,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopChip(
            label: strings.cookStepCounter(
              _recipe == null || totalSteps == 0 ? 0 : _currentStepIndex + 1,
              totalSteps,
            ),
            selected: false,
            showSelectedIcon: false,
            onSelected: null,
          ),
        ],
      ),
    );
  }

  Widget _cookContent(
    BuildContext context,
    AppLocalizations strings,
    String languageCode,
  ) {
    final recipe = _recipe!;
    final step = _currentStep;
    final title = _localized(recipe.title, languageCode);
    final stepText = step == null
        ? strings.cookNoSteps
        : _localized(step.text, languageCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: math
                .min(240, MediaQuery.sizeOf(context).height * 0.34)
                .toDouble(),
          ),
          child: StickerCard(
            key: const ValueKey('cook-step-card'),
            backgroundColor: OB.sunshine,
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: PopChip(
                          label: title,
                          selected: false,
                          showSelectedIcon: false,
                          onSelected: null,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: OB.coralTint,
                          border: Border.all(
                            color: OB.black,
                            width: OB.outline,
                          ),
                          borderRadius: BorderRadius.circular(OB.radiusPill),
                          boxShadow: const [OB.buttonShadow],
                        ),
                        child: const Icon(
                          Icons.front_hand_rounded,
                          color: OB.black,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    stepText,
                    key: const ValueKey('cook-current-step'),
                    style: Theme.of(context).textTheme.displaySmall
                        ?.copyWith(color: OB.black, height: 1.08),
                  ),
                  if (step?.cue != null) ...[
                    const SizedBox(height: 12),
                    cue_widget.CueSticker(
                      cue: {'en': step?.cue?.en, 'hi': step?.cue?.hi},
                      cueType: _mapCueType(step?.cueType),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (_videoPlayer case final videoPlayer?
            when videoPlayer.value.isInitialized) ...[
          const SizedBox(height: 16),
          StickerCard(
            backgroundColor: OB.white,
            padding: const EdgeInsets.all(8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(OB.radiusInput),
              child: AspectRatio(
                aspectRatio: videoPlayer.value.aspectRatio,
                child: VideoPlayer(videoPlayer),
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        _stepControls(context, strings, step),
        const SizedBox(height: 6),
        _playbackControls(context, strings),
        if (_isDemoPlayback) ...[
          const SizedBox(height: 4),
          Text(
            strings.cookDemoPlayback,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: OB.black, fontWeight: FontWeight.w700),
          ),
        ],
        if (_playbackFailed) ...[
          const SizedBox(height: 12),
          BowlyToast(
            variant: BowlyFeedbackVariant.warning,
            message: strings.cookPlaybackFailed,
          ),
          const SizedBox(height: 4),
          BowlyButton(
            label: strings.retry,
            variant: BowlyButtonVariant.ghost,
            onPressed: () => unawaited(_retryPlayback()),
          ),
        ],
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                strings.captionsLabel,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            PopChip(
              label: _captionsEnabled
                  ? strings.cookCaptionsOn
                  : strings.cookCaptionsOff,
              selected: _captionsEnabled,
              onSelected: (_) =>
                  setState(() => _captionsEnabled = !_captionsEnabled),
            ),
          ],
        ),
        if (_captionsEnabled) ...[
          const SizedBox(height: 4),
          StickerCard(
            backgroundColor: OB.seaTint,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.closed_caption_outlined,
                  color: OB.black,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _captionFor(languageCode),
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: OB.black),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 4),
        BowlyButton(
          label: strings.askBowly,
          variant: BowlyButtonVariant.secondary,
          onPressed: step == null
              ? null
              : () => context.push(
                  '/chat/${recipe.id}?step_id=${Uri.encodeQueryComponent(step.id)}',
                ),
        ),
        if (_wakeLockFailed) ...[
          const SizedBox(height: 12),
          BowlyToast(
            variant: BowlyFeedbackVariant.info,
            message: strings.cookWakeLockUnavailable,
          ),
        ],
      ],
    );
  }

  Widget _stepControls(
    BuildContext context,
    AppLocalizations strings,
    Step? step,
  ) {
    return Row(
      children: [
        IconButton(
          tooltip: strings.cookPreviousStep,
          onPressed: _recipe == null || _recipe!.steps.isEmpty
              ? null
              : () => unawaited(_selectStep(_currentStepIndex - 1)),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          style: IconButton.styleFrom(
            backgroundColor: OB.white,
            foregroundColor: OB.black,
            side: const BorderSide(color: OB.black, width: OB.outline),
            shape: const CircleBorder(),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: BowlyButton(
            label: strings.cookReplayStep,
            variant: BowlyButtonVariant.secondary,
            onPressed: step?.startS == null
                ? null
                : () => unawaited(_replayStep(step!)),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: strings.cookNextStep,
          onPressed: _recipe == null || _recipe!.steps.isEmpty
              ? null
              : () => unawaited(_selectStep(_currentStepIndex + 1)),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          style: IconButton.styleFrom(
            backgroundColor: OB.white,
            foregroundColor: OB.black,
            side: const BorderSide(color: OB.black, width: OB.outline),
            shape: const CircleBorder(),
          ),
          icon: const Icon(Icons.arrow_forward_rounded),
        ),
      ],
    );
  }

  Widget _playbackControls(BuildContext context, AppLocalizations strings) {
    final totalSeconds = math.max(1.0, _duration.inMilliseconds / 1000);
    final currentSeconds = (_position.inMilliseconds / 1000)
        .clamp(0, totalSeconds)
        .toDouble();

    return Row(
      children: [
        IconButton(
          tooltip: _isPlaying ? strings.cookPause : strings.cookPlay,
          onPressed: _isPlaying
              ? () => unawaited(_pausePlayback())
              : () => unawaited(_startPlayback()),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          style: IconButton.styleFrom(
            backgroundColor: OB.sunshine,
            foregroundColor: OB.black,
            side: const BorderSide(color: OB.black, width: OB.outline),
            shape: const CircleBorder(),
          ),
          icon: Icon(
            _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 30,
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.cookVoiceLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: OB.black,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      strings.cookPlaybackCounter(
                        _formatTime(_position),
                        _formatTime(_duration),
                      ),
                      maxLines: 1,
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: OB.black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: OB.black,
                  inactiveTrackColor: OB.white,
                  thumbColor: OB.black,
                  overlayColor: Colors.transparent,
                ),
                child: Slider(
                  key: const ValueKey('cook-playback-slider'),
                  min: 0,
                  max: totalSeconds,
                  value: currentSeconds,
                  semanticFormatterCallback: (seconds) =>
                      strings.cookSeekPosition(
                        _formatTime(
                          Duration(milliseconds: (seconds * 1000).round()),
                        ),
                      ),
                  onChanged: _duration == Duration.zero
                      ? null
                      : (seconds) => unawaited(
                          _seek(
                            Duration(milliseconds: (seconds * 1000).round()),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _drawerHandle(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
  ) {
    final step = _currentStep;
    final ingredientCount = step?.ingredientIds.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('cook-ingredients-handle'),
          borderRadius: BorderRadius.circular(OB.radiusCard),
          onTap: () =>
              unawaited(_showIngredientDrawer(context, strings, recipe)),
          child: StickerCard(
            backgroundColor: OB.white,
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: OB.black,
                    borderRadius: BorderRadius.circular(OB.radiusPill),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.checklist_rounded, color: OB.black),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        strings.cookIngredientsForStep(ingredientCount),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: OB.black,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_up_rounded,
                      color: OB.black,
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

  Future<void> _showIngredientDrawer(
    BuildContext context,
    AppLocalizations strings,
    Recipe recipe,
  ) async {
    final wasPlaying = _isPlaying;
    if (wasPlaying) await _pausePlayback();
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final step = _currentStep;
          final ingredients = recipe.ingredients
              .where(
                (ingredient) =>
                    step?.ingredientIds.contains(ingredient.id) ?? false,
              )
              .toList();
          final progress = _progress;

          return DraggableScrollableSheet(
            initialChildSize: 0.64,
            minChildSize: 0.38,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) => Container(
              decoration: const BoxDecoration(
                color: OB.sand,
                border: Border(
                  top: BorderSide(color: OB.black, width: OB.outline),
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(OB.radiusCard),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: OB.black,
                      borderRadius: BorderRadius.circular(OB.radiusPill),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Text(
                      strings.cookIngredientsForStep(ingredients.length),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: OB.black,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ingredients.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                strings.cookNoIngredients,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(color: OB.black),
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(20, 4, 24, 24),
                            itemCount: ingredients.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final ingredient = ingredients[index];
                              final quantity =
                                  _scaledQuantities[ingredient.id] ??
                                  ingredient.quantity;
                              return ChecklistTile(
                                name: _localized(
                                  ingredient.name,
                                  Localizations.localeOf(context).languageCode,
                                ),
                                quantity: QuantityText(
                                  value: quantity.value,
                                  unit: QuantityUnit.fromWireValue(
                                    quantity.unit == Unit.to_taste
                                        ? 'to_taste'
                                        : quantity.unit.name,
                                  ),
                                  qualifier: QuantityQualifier.fromWireValue(
                                    quantity.qualifier?.name ?? 'exact',
                                  ),
                                ),
                                completed:
                                    progress?.checkedIngredientIds.contains(
                                      ingredient.id,
                                    ) ??
                                    false,
                                onCompletedChanged: (completed) {
                                  _toggleIngredient(ingredient.id, completed);
                                  setSheetState(() {});
                                },
                                onEdit: null,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (wasPlaying && mounted) await _startPlayback();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });

    try {
      final repository = ref.read(recipeRepositoryProvider);
      final recipe = await repository.getRecipe(widget.recipeId);
      final savedProgress = await repository.getProgress(widget.recipeId);
      final scale = savedProgress.servings == recipe.baseServings
          ? null
          : await repository.scale(recipe.id, servings: savedProgress.servings);
      final requestedStepIndex = widget.stepId == null
          ? -1
          : recipe.steps.indexWhere((step) => step.id == widget.stepId);
      final savedStepIndex = savedProgress.currentStepId == null
          ? -1
          : recipe.steps.indexWhere(
              (step) => step.id == savedProgress.currentStepId,
            );
      final initialStepIndex = requestedStepIndex >= 0
          ? requestedStepIndex
          : savedStepIndex >= 0
          ? savedStepIndex
          : 0;
      final initialStep = recipe.steps.isEmpty
          ? null
          : recipe.steps[initialStepIndex];
      final progress = RecipeProgress(
        servings: savedProgress.servings,
        checkedIngredientIds: savedProgress.checkedIngredientIds,
        currentStepId: initialStep?.id,
        updatedAt: savedProgress.updatedAt,
      );
      final inferredDuration = recipe.steps.fold<double>(
        0,
        (duration, step) => math.max(duration, step.endS ?? 0),
      );
      final durationSeconds = recipe.media?.durationS ?? inferredDuration;

      setState(() {
        _recipe = recipe;
        _progress = progress;
        _scaledQuantities = {
          for (final item in scale?.ingredients ?? []) item.id: item.quantity,
        };
        _currentStepIndex = initialStepIndex;
        _duration = Duration(milliseconds: (durationSeconds * 1000).round());
        _position = Duration(
          milliseconds: ((initialStep?.startS ?? 0) * 1000).round(),
        );
        _isLoading = false;
        _progressDirty = progress.currentStepId != savedProgress.currentStepId;
      });

      if (_progressDirty) _queueProgressSave();

      if (useMock) {
        if (mounted) setState(() => _isDemoPlayback = true);
      } else {
        try {
          await _initializePlayback(recipe);
        } catch (error, stackTrace) {
          _reportError(error, stackTrace, 'Preparing cook mode playback');
          if (mounted) setState(() => _playbackFailed = true);
        }
      }
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Loading cook mode');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _initializePlayback(Recipe recipe) async {
    final repository = ref.read(recipeRepositoryProvider);
    final media = recipe.media;
    if (media == null) return;
    final videoKey = media.videoS3Key;

    if (videoKey != null && videoKey.isNotEmpty) {
      final url = await repository.getMediaUrl(
        recipe.id,
        type: 'video',
        key: videoKey,
      );
      final uri = _mediaUri(url);
      final controller = VideoPlayerController.networkUrl(uri);
      _videoPlayer = controller;
      await controller.initialize();
      controller.addListener(_syncVideoState);
      if (_position > Duration.zero) await controller.seekTo(_position);
      if (mounted) setState(() {});
      return;
    }

    final audioKey = media.cleanAudioS3Key ?? media.audioS3Key;
    if (audioKey == null || audioKey.isEmpty) return;
    final url = await repository.getMediaUrl(
      recipe.id,
      type: media.cleanAudioS3Key == null ? 'audio' : 'clean_audio',
      key: audioKey,
    );
    final player = AudioPlayer();
    _audioPlayer = player;
    _audioPositionSubscription = player.positionStream.listen(_updatePosition);
    _audioDurationSubscription = player.durationStream.listen((duration) {
      if (duration != null && mounted) {
        setState(() => _duration = duration);
      }
    });
    _audioStateSubscription = player.playerStateStream.listen((state) {
      if (mounted) setState(() => _isPlaying = state.playing);
    });
    await player.setUrl(_mediaUri(url).toString());
    if (_position > Duration.zero) await player.seek(_position);
  }

  Uri _mediaUri(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw const FormatException('The media URL is not a valid HTTP URL.');
    }
    return uri;
  }

  Future<void> _retryPlayback() async {
    await _disposePlayback();
    if (!mounted || _recipe == null) return;
    setState(() => _playbackFailed = false);
    try {
      await _initializePlayback(_recipe!);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Retrying cook mode playback');
      if (mounted) setState(() => _playbackFailed = true);
    }
  }

  Future<void> _disposePlayback() async {
    _demoTimer?.cancel();
    _demoTimer = null;
    await _audioPositionSubscription?.cancel();
    await _audioDurationSubscription?.cancel();
    await _audioStateSubscription?.cancel();
    _audioPositionSubscription = null;
    _audioDurationSubscription = null;
    _audioStateSubscription = null;
    final audioPlayer = _audioPlayer;
    _audioPlayer = null;
    await audioPlayer?.dispose();
    final videoPlayer = _videoPlayer;
    _videoPlayer = null;
    if (videoPlayer != null) {
      videoPlayer.removeListener(_syncVideoState);
      await videoPlayer.dispose();
    }
  }

  void _syncVideoState() {
    final value = _videoPlayer?.value;
    if (value == null || !value.isInitialized || !mounted) return;
    _updatePosition(value.position, duration: value.duration);
    if (_isPlaying != value.isPlaying) {
      setState(() => _isPlaying = value.isPlaying);
    }
  }

  void _updatePosition(Duration position, {Duration? duration}) {
    if (!mounted) return;
    final stepIndex = _stepIndexAt(position);
    final stepChanged = stepIndex != null && stepIndex != _currentStepIndex;
    setState(() {
      _position = position;
      if (duration != null && duration > Duration.zero) _duration = duration;
      if (stepIndex != null && stepChanged) {
        _currentStepIndex = stepIndex;
      }
    });
    if (stepIndex != null && stepChanged) {
      final step = _recipe!.steps[stepIndex];
      _updateProgress(currentStepId: step.id);
    }
    final segmentEnd = _segmentEnd;
    if (segmentEnd != null && position >= segmentEnd) {
      _segmentEnd = null;
      unawaited(_pausePlayback());
    }
  }

  int? _stepIndexAt(Duration position) {
    final steps = _recipe?.steps ?? const <Step>[];
    final seconds = position.inMilliseconds / 1000;
    for (var index = 0; index < steps.length; index++) {
      final step = steps[index];
      final start = step.startS;
      final end = step.endS;
      if (start != null && end != null && seconds >= start && seconds <= end) {
        return index;
      }
    }
    return null;
  }

  Future<void> _selectStep(int requestedIndex) async {
    final steps = _recipe?.steps ?? const <Step>[];
    if (steps.isEmpty) return;
    final index = requestedIndex.clamp(0, steps.length - 1).toInt();
    final step = steps[index];
    setState(() {
      _currentStepIndex = index;
      _segmentEnd = null;
    });
    _updateProgress(currentStepId: step.id);
    final startS = step.startS;
    if (startS != null) {
      await _seek(Duration(milliseconds: (startS * 1000).round()));
    }
  }

  Future<void> _replayStep(Step step) async {
    final startS = step.startS;
    if (startS == null) return;
    _segmentEnd = step.endS == null
        ? null
        : Duration(milliseconds: (step.endS! * 1000).round());
    await _seek(Duration(milliseconds: (startS * 1000).round()));
    await _startPlayback();
  }

  Future<void> _seek(Duration position) async {
    final safePosition = position < Duration.zero
        ? Duration.zero
        : position > _duration
        ? _duration
        : position;
    try {
      if (_isDemoPlayback) {
        if (_duration <= Duration.zero) return;
        _updatePosition(safePosition);
      } else if (_videoPlayer != null) {
        await _videoPlayer!.seekTo(safePosition);
      } else if (_audioPlayer != null) {
        await _audioPlayer!.seek(safePosition);
      } else {
        _updatePosition(safePosition);
      }
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Seeking cook mode playback');
      if (mounted) setState(() => _playbackFailed = true);
    }
  }

  Future<void> _startPlayback() async {
    try {
      if (_isDemoPlayback) {
        if (_duration > Duration.zero && _position >= _duration) {
          _updatePosition(Duration.zero);
        }
        _demoTimer?.cancel();
        _demoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          final nextPosition = _position + const Duration(seconds: 1);
          if (_duration > Duration.zero && nextPosition >= _duration) {
            _updatePosition(_duration);
            _demoTimer?.cancel();
            _demoTimer = null;
            if (mounted) setState(() => _isPlaying = false);
            return;
          }
          _updatePosition(nextPosition);
        });
        if (mounted) setState(() => _isPlaying = true);
      } else if (_videoPlayer != null) {
        await _videoPlayer!.play();
      } else if (_audioPlayer != null) {
        await _audioPlayer!.play();
      }
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Starting cook mode playback');
      if (mounted) setState(() => _playbackFailed = true);
    }
  }

  Future<void> _pausePlayback() async {
    _demoTimer?.cancel();
    _demoTimer = null;
    try {
      if (_videoPlayer != null) {
        await _videoPlayer!.pause();
      } else if (_audioPlayer != null) {
        await _audioPlayer!.pause();
      }
      if (mounted) setState(() => _isPlaying = false);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Pausing cook mode playback');
      if (mounted) setState(() => _playbackFailed = true);
    }
  }

  void _toggleIngredient(String ingredientId, bool completed) {
    final progress = _progress;
    if (progress == null) return;
    final checkedIds = progress.checkedIngredientIds.toSet();
    if (completed) {
      checkedIds.add(ingredientId);
    } else {
      checkedIds.remove(ingredientId);
    }
    _updateProgress(checkedIngredientIds: checkedIds.toList());
  }

  void _updateProgress({
    String? currentStepId,
    List<String>? checkedIngredientIds,
  }) {
    final progress = _progress;
    if (progress == null) return;
    final updated = RecipeProgress(
      servings: progress.servings,
      checkedIngredientIds:
          checkedIngredientIds ?? progress.checkedIngredientIds,
      currentStepId: currentStepId ?? progress.currentStepId,
      updatedAt: DateTime.now(),
    );
    setState(() {
      _progress = updated;
      _progressDirty = true;
      _progressSaveFailed = false;
    });
    _queueProgressSave();
  }

  void _queueProgressSave() {
    _progressTimer?.cancel();
    _progressTimer = Timer(
      const Duration(milliseconds: 350),
      _scheduleProgressFlush,
    );
  }

  void _scheduleProgressFlush() {
    unawaited(_flushProgress().then((_) {}));
  }

  Future<bool> _flushProgress({bool notify = true}) async {
    _progressTimer?.cancel();
    _progressTimer = null;
    if (notify && mounted) setState(() => _progressSaveFailed = false);
    final repository = ref.read(recipeRepositoryProvider);
    try {
      while (_progressDirty) {
        final pending = _progressSave;
        if (pending != null) {
          await pending;
          continue;
        }
        final progress = _progress;
        if (progress == null) break;
        _progressDirty = false;
        final save = repository.putProgress(widget.recipeId, progress);
        _progressSave = save;
        try {
          await save;
        } finally {
          if (identical(_progressSave, save)) _progressSave = null;
        }
      }
      return true;
    } catch (error, stackTrace) {
      _progressDirty = true;
      _reportError(error, stackTrace, 'Saving cook mode progress');
      if (notify && mounted) setState(() => _progressSaveFailed = true);
      return false;
    }
  }

  Future<void> _exit() async {
    if (_isExiting) return;
    _isExiting = true;
    if (!await _flushProgress() || !mounted) {
      _isExiting = false;
      return;
    }
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    context.pop<RecipeProgress>(_progress);
  }

  Future<void> _enableWakeLock() async {
    try {
      await WakelockPlus.enable();
    } on PlatformException catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Enabling cook mode wake lock');
      if (mounted) setState(() => _wakeLockFailed = true);
    } on MissingPluginException catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Enabling cook mode wake lock');
      if (mounted) setState(() => _wakeLockFailed = true);
    }
  }

  Future<void> _disableWakeLock() async {
    try {
      await _wakeLockOperation;
      await WakelockPlus.disable();
    } on PlatformException catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Disabling cook mode wake lock');
    } on MissingPluginException catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Disabling cook mode wake lock');
    }
  }

  String _captionFor(String languageCode) {
    final segments = _recipe?.transcript?.segments ?? const [];
    final seconds = _position.inMilliseconds / 1000;
    for (final segment in segments) {
      if (seconds >= segment.startS && seconds <= segment.endS) {
        final translation = _localized(segment.translations, languageCode);
        return translation.isNotEmpty ? translation : segment.text;
      }
    }
    return AppLocalizations.of(context)!.cookCaptionUnavailable;
  }

  String _localized(LocalizedText? value, String languageCode) {
    if (value == null) return '';
    final selected = languageCode == 'hi' ? value.hi : value.en;
    if (selected != null && selected.isNotEmpty) return selected;
    final english = value.en;
    if (english != null && english.isNotEmpty) return english;
    final hindi = value.hi;
    return hindi ?? '';
  }

  cue_widget.CueType? _mapCueType(CueType? cueType) =>
      cueType == null ? null : cue_widget.CueType.values.byName(cueType.name);

  String _formatTime(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _reportError(Object error, StackTrace stackTrace, String context) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'Cook mode',
        context: ErrorDescription(context),
      ),
    );
  }

  Step? get _currentStep {
    final steps = _recipe?.steps ?? const <Step>[];
    if (steps.isEmpty || _currentStepIndex >= steps.length) return null;
    return steps[_currentStepIndex];
  }
}
