import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/stage_progress.dart';
import '../../widgets/sticker_card.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({required this.jobId, super.key});

  final String jobId;

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  Timer? _pollTimer;
  Job? _job;
  bool _polling = false;
  bool _retrying = false;
  bool _loadFailed = false;
  bool _navigationStarted = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    unawaited(_poll());
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_poll());
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final job = _job;

    return Scaffold(
      backgroundColor: OB.lagoon,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (job?.status == JobStatus.failed)
                      _buildErrorCard(
                        strings: strings,
                        title: strings.processingFailedTitle,
                        message: strings.processingFailedMessage,
                        showRetryJob: true,
                      )
                    else if (job == null && _loadFailed)
                      _buildErrorCard(
                        strings: strings,
                        title: strings.processingFailedTitle,
                        message: strings.processingLoadFailed,
                        showRetryJob: false,
                      )
                    else
                      _buildProgress(strings, job),
                    if (_actionError != null) ...[
                      const SizedBox(height: 16),
                      BowlyToast(
                        variant: BowlyFeedbackVariant.error,
                        message: _actionError!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
              child: Column(
                children: [
                  Text(
                    strings.processingFooter,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: OB.black),
                  ),
                  const SizedBox(height: 12),
                  BowlyButton(
                    label: strings.processingGoHome,
                    variant: BowlyButtonVariant.ghost,
                    onPressed: () => context.go('/home'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgress(AppLocalizations strings, Job? job) {
    final stageLabels = _stageLabels(strings, hasVideo: job?.hasVideo ?? false);
    final stageIndex = _stageIndex(job);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.processingTitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: OB.black),
        ),
        const SizedBox(height: 16),
        Center(
          child: StickerCard(
            backgroundColor: OB.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              children: [
                const Icon(
                  Icons.soup_kitchen_rounded,
                  size: 52,
                  color: OB.black,
                ),
                const SizedBox(height: 4),
                Text(
                  strings.processingIllustrationLabel,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: OB.black),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Text(
            stageLabels[stageIndex],
            key: ValueKey(stageIndex),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: OB.black),
          ),
        ),
        const SizedBox(height: 16),
        StageProgress.bar(
          stageLabel: strings.processingStepCounter(
            stageIndex + 1,
            stageLabels.length,
          ),
          progressPercent: (job?.progressPct ?? 0).toDouble(),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = (constraints.maxWidth - 16) / 3;
            return Wrap(
              spacing: 8,
              runSpacing: 10,
              children: List<Widget>.generate(stageLabels.length, (index) {
                final isComplete =
                    job?.stage == JobStage.done || index < stageIndex;
                final isCurrent = !isComplete && index == stageIndex;
                final color = isComplete
                    ? OB.lagoonTint
                    : isCurrent
                    ? OB.sunshineTint
                    : OB.white;
                return SizedBox(
                  width: itemWidth,
                  child: Semantics(
                    label: stageLabels[index],
                    child: StickerCard(
                      backgroundColor: color,
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        children: [
                          if (isComplete)
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: OB.black,
                            )
                          else
                            Text(
                              '${index + 1}',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: OB.black),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            stageLabels[index],
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: OB.black,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
        if (_loadFailed) ...[
          const SizedBox(height: 16),
          BowlyToast(
            variant: BowlyFeedbackVariant.warning,
            message: strings.processingLoadFailed,
          ),
          const SizedBox(height: 12),
          BowlyButton(label: strings.retry, onPressed: _polling ? null : _poll),
        ],
      ],
    );
  }

  Widget _buildErrorCard({
    required AppLocalizations strings,
    required String title,
    required String message,
    required bool showRetryJob,
  }) {
    return StickerCard(
      backgroundColor: OB.coralTint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.warning_rounded, color: OB.black, size: 40),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: OB.black),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: OB.black),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              BowlyButton(
                label: showRetryJob
                    ? strings.processingTryAgain
                    : strings.retry,
                onPressed: _retrying || _polling
                    ? null
                    : showRetryJob
                    ? _retryJob
                    : _poll,
              ),
              BowlyButton(
                label: strings.processingChangeFile,
                variant: BowlyButtonVariant.ghost,
                onPressed: () => context.go('/add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _poll() async {
    if (_polling ||
        _retrying ||
        _navigationStarted ||
        _job?.status == JobStatus.failed ||
        !mounted) {
      return;
    }
    setState(() => _polling = true);
    try {
      final job = await ref.read(recipeRepositoryProvider).getJob(widget.jobId);
      if (!mounted) return;
      setState(() {
        _job = job;
        _loadFailed = false;
      });
      if (job.status == JobStatus.succeeded) {
        await _openResult(job);
      }
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Checking recipe processing status');
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _polling = false);
    }
  }

  Future<void> _openResult(Job job) async {
    if (_navigationStarted) return;
    _navigationStarted = true;
    try {
      final recipe = await ref
          .read(recipeRepositoryProvider)
          .getRecipe(job.recipeId);
      if (!mounted) return;
      final route = recipe.status == RecipeStatus.ready
          ? '/recipe/${recipe.id}'
          : '/review/${recipe.id}';
      context.go(route);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Opening the processed recipe');
      _navigationStarted = false;
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _retryJob() async {
    setState(() {
      _retrying = true;
      _actionError = null;
    });
    try {
      final job = await ref
          .read(recipeRepositoryProvider)
          .retryJob(widget.jobId);
      if (mounted) {
        setState(() {
          _job = job;
          _loadFailed = false;
        });
      }
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Retrying recipe processing');
      if (mounted) {
        setState(
          () =>
              _actionError = AppLocalizations.of(context)!
                  .processingRetryFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  int _stageIndex(Job? job) {
    final hasVideo = job?.hasVideo ?? false;
    return switch (job?.stage) {
      JobStage.transcribing => 1,
      JobStage.extracting => 2,
      JobStage.detecting_uncertainty => 3,
      JobStage.verifying_video => hasVideo ? 4 : 3,
      JobStage.translating => hasVideo ? 5 : 4,
      JobStage.finalising || JobStage.done => hasVideo ? 6 : 5,
      JobStage.queued || JobStage.uploaded || JobStage.denoising || null => 0,
    };
  }

  List<String> _stageLabels(
    AppLocalizations strings, {
    required bool hasVideo,
  }) => [
    strings.processingStageDenoising,
    strings.processingStageTranscribing,
    strings.processingStageExtracting,
    strings.processingStageUncertainty,
    if (hasVideo) strings.processingStageVerifyingVideo,
    strings.processingStageTranslating,
    strings.processingStageFinalising,
  ];

  void _reportError(Object error, StackTrace stackTrace, String action) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'recipe processing',
        context: ErrorDescription(action),
      ),
    );
  }
}
