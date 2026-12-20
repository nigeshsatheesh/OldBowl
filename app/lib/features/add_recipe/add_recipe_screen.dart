import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../../core/flags.dart';
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_input.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/sticker_card.dart';

class AddRecipeScreen extends ConsumerStatefulWidget {
  const AddRecipeScreen({super.key});

  @override
  ConsumerState<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends ConsumerState<AddRecipeScreen>
    with SingleTickerProviderStateMixin {
  static const _allowedExtensions = ['mp3', 'm4a', 'wav', 'aac', 'ogg'];
  static const _maxAudioBytes = 25 * 1024 * 1024;
  static const _allowedVideoExtensions = ['mp4', 'mov'];
  static const _maxVideoBytes = kMaxVideoMb * 1024 * 1024;

  final AudioRecorder _recorder = AudioRecorder();
  final TextEditingController _titleController = TextEditingController();
  late final AnimationController _waveformController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _recordingTimer;
  String? _audioPath;
  String? _audioName;
  String? _videoPath;
  String? _videoName;
  late String _language;
  int _recordingSeconds = 0;
  bool _includeVideo = false;
  bool _isRecording = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _language = ref.read(localeProvider).languageCode;
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _waveformController.dispose();
    _titleController.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: OB.sand,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: strings.backLabel,
                    onPressed: () => context.pop(),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, color: OB.black),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      strings.addRecipeTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall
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
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildRecorder(strings),
                        const SizedBox(height: 20),
                        _buildAudioPicker(strings),
                        if (enableM2) ...[
                          const SizedBox(height: 16),
                          _buildVideoOption(strings),
                          if (_includeVideo) ...[
                            const SizedBox(height: 12),
                            _buildVideoPicker(strings),
                          ],
                        ],
                        const SizedBox(height: 20),
                        Text(
                          strings.addRecipeLanguagePrompt,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: OB.black),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            PopChip(
                              label: strings.englishLanguage,
                              selected: _language == 'en',
                              onSelected: (selected) {
                                if (selected) setState(() => _language = 'en');
                              },
                            ),
                            PopChip(
                              label: strings.hindiLanguage,
                              selected: _language == 'hi',
                              onSelected: (selected) {
                                if (selected) setState(() => _language = 'hi');
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          strings.addRecipeTitleOptional,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: OB.black),
                        ),
                        const SizedBox(height: 8),
                        BowlyInput(
                          controller: _titleController,
                          hintText: strings.addRecipeTitleHint,
                          onSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 24),
                        BowlyButton(
                          label: strings.addRecipeCookItUp,
                          onPressed: _submitting ? null : _submit,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecorder(AppLocalizations strings) {
    final recordLabel = _isRecording
        ? strings.addRecipeRecordingHint
        : strings.addRecipeRecordHint;

    return Column(
      children: [
        GestureDetector(
          onTap: _submitting ? null : _toggleRecording,
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: OB.coral,
              shape: BoxShape.circle,
              border: Border.all(color: OB.black, width: OB.outline),
              boxShadow: const [OB.cardShadow],
            ),
            child: Icon(
              _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
              color: OB.black,
              size: 48,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _formatDuration(_recordingSeconds),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: OB.black),
        ),
        const SizedBox(height: 8),
        _buildWaveform(),
        const SizedBox(height: 8),
        Text(
          recordLabel,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: OB.black),
        ),
      ],
    );
  }

  Widget _buildWaveform() {
    const heights = [16.0, 25.0, 32.0, 21.0, 38.0, 23.0, 31.0, 18.0, 35.0];
    return SizedBox(
      height: 40,
      child: AnimatedBuilder(
        animation: _waveformController,
        builder: (context, child) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List<Widget>.generate(heights.length, (index) {
            final wave = _isRecording
                ? (0.72 +
                      0.28 *
                          math.sin(
                            (_waveformController.value * math.pi * 2) +
                                index * 0.8,
                          ))
                : 0.68;
            return Container(
              width: 5,
              height: heights[index] * wave,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: index.isEven ? OB.sunshine : OB.lagoon,
                border: Border.all(color: OB.black, width: 1),
                borderRadius: BorderRadius.circular(OB.radiusPill),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildAudioPicker(AppLocalizations strings) {
    return GestureDetector(
      onTap: _submitting ? null : _pickAudio,
      child: StickerCard(
        backgroundColor: OB.white,
        child: Row(
          children: [
            const Icon(Icons.audio_file_rounded, color: OB.black, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _audioName == null
                        ? strings.addRecipeUploadAudio
                        : strings.addRecipeSelectedAudio,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: OB.black),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _audioName ?? strings.addRecipeUploadDetails,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: OB.black),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              _audioName == null
                  ? Icons.upload_file_rounded
                  : Icons.edit_rounded,
              color: OB.black,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoOption(AppLocalizations strings) {
    return StickerCard(
      backgroundColor: OB.white,
      child: Row(
        children: [
          const Icon(Icons.videocam_rounded, color: OB.black, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              strings.addRecipeVideoToggle,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: OB.black),
            ),
          ),
          Switch(
            value: _includeVideo,
            onChanged: _submitting
                ? null
                : (value) => setState(() => _includeVideo = value),
            activeThumbColor: OB.black,
            activeTrackColor: OB.lagoon,
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPicker(AppLocalizations strings) {
    return GestureDetector(
      onTap: _submitting ? null : _pickVideo,
      child: StickerCard(
        backgroundColor: OB.seaTint,
        child: Row(
          children: [
            const Icon(Icons.video_file_rounded, color: OB.black, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _videoName == null
                        ? strings.addRecipeUploadVideo
                        : strings.addRecipeSelectedVideo,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: OB.black),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _videoName ??
                        strings.addRecipeVideoUploadDetails(kMaxVideoMb),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: OB.black),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              _videoName == null
                  ? Icons.upload_file_rounded
                  : Icons.edit_rounded,
              color: OB.black,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
      return;
    }

    final strings = AppLocalizations.of(context)!;
    final allowed = await _confirmMicrophone(strings);
    if (!mounted || !allowed) return;

    try {
      if (!await _recorder.hasPermission()) {
        _showToast(
          strings.addRecipeMicrophoneDenied,
          BowlyFeedbackVariant.warning,
        );
        return;
      }

      final path =
          '${Directory.systemTemp.path}${Platform.pathSeparator}oldbowl-${DateTime.now().microsecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (!mounted) return;
      setState(() {
        _audioPath = null;
        _audioName = null;
        _recordingSeconds = 0;
        _isRecording = true;
      });
      _waveformController.repeat();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordingSeconds++);
      });
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Starting audio recording');
      if (mounted) {
        _showToast(
          strings.addRecipeRecordingFailed,
          BowlyFeedbackVariant.error,
        );
      }
    }
  }

  Future<bool> _confirmMicrophone(AppLocalizations strings) async {
    final decision = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: StickerCard(
          backgroundColor: OB.sunshineTint,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.mic_rounded, color: OB.black),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.addRecipePermissionTitle,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: OB.black),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                strings.addRecipePermissionMessage,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: OB.black),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  BowlyButton(
                    label: strings.addRecipeNotNow,
                    variant: BowlyButtonVariant.ghost,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                  BowlyButton(
                    label: strings.addRecipeAllowMicrophone,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return decision ?? false;
  }

  Future<void> _stopRecording() async {
    final strings = AppLocalizations.of(context)!;
    _recordingTimer?.cancel();
    _recordingTimer = null;
    _waveformController.stop();

    try {
      final path = await _recorder.stop();
      if (!mounted) return;
      if (path == null) {
        setState(() => _isRecording = false);
        _showToast(
          strings.addRecipeRecordingFailed,
          BowlyFeedbackVariant.error,
        );
        return;
      }
      final size = await File(path).length();
      if (size > _maxAudioBytes) {
        setState(() {
          _isRecording = false;
          _audioPath = null;
          _audioName = null;
        });
        _showToast(
          strings.addRecipeAudioTooLarge,
          BowlyFeedbackVariant.warning,
        );
        return;
      }
      setState(() {
        _isRecording = false;
        _audioPath = path;
        _audioName = strings.addRecipeSelectedAudio;
      });
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Stopping audio recording');
      if (mounted) {
        setState(() => _isRecording = false);
        _showToast(
          strings.addRecipeRecordingFailed,
          BowlyFeedbackVariant.error,
        );
      }
    }
  }

  Future<void> _pickAudio() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );
      if (!mounted || file == null) return;
      final extension = file.extension?.toLowerCase();
      if (extension == null || !_allowedExtensions.contains(extension)) {
        _showToast(
          strings.addRecipeUnsupportedAudio,
          BowlyFeedbackVariant.warning,
        );
        return;
      }
      final path = file.path;
      if (path == null || path.isEmpty) {
        _showToast(
          strings.addRecipeFilePickerFailed,
          BowlyFeedbackVariant.error,
        );
        return;
      }
      final size = await file.length() ?? await File(path).length();
      if (size > _maxAudioBytes) {
        _showToast(
          strings.addRecipeAudioTooLarge,
          BowlyFeedbackVariant.warning,
        );
        return;
      }
      setState(() {
        _audioPath = path;
        _audioName = file.name;
      });
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Selecting an audio file');
      if (mounted) {
        _showToast(
          strings.addRecipeFilePickerFailed,
          BowlyFeedbackVariant.error,
        );
      }
    }
  }

  Future<void> _pickVideo() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _allowedVideoExtensions,
      );
      if (!mounted || file == null) return;
      final extension = file.extension?.toLowerCase();
      if (extension == null || !_allowedVideoExtensions.contains(extension)) {
        _showToast(
          strings.addRecipeUnsupportedVideo,
          BowlyFeedbackVariant.warning,
        );
        return;
      }
      final path = file.path;
      if (path == null || path.isEmpty) {
        _showToast(
          strings.addRecipeVideoPickerFailed,
          BowlyFeedbackVariant.error,
        );
        return;
      }
      final size = await file.length() ?? await File(path).length();
      if (size > _maxVideoBytes) {
        _showToast(
          strings.addRecipeVideoTooLarge(kMaxVideoMb),
          BowlyFeedbackVariant.warning,
        );
        return;
      }
      setState(() {
        _videoPath = path;
        _videoName = file.name;
      });
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Selecting a video file');
      if (mounted) {
        _showToast(
          strings.addRecipeVideoPickerFailed,
          BowlyFeedbackVariant.error,
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_isRecording) {
      await _stopRecording();
      if (!mounted) return;
    }
    final strings = AppLocalizations.of(context)!;
    final audioPath = _audioPath;
    if (audioPath == null) {
      _showToast(strings.addRecipeAudioRequired, BowlyFeedbackVariant.warning);
      return;
    }
    if (_includeVideo && _videoPath == null) {
      _showToast(strings.addRecipeVideoRequired, BowlyFeedbackVariant.warning);
      return;
    }

    setState(() => _submitting = true);
    try {
      final result = await ref
          .read(recipeRepositoryProvider)
          .createRecipe(
            audioPath: audioPath,
            videoPath: _includeVideo ? _videoPath : null,
            language: _language,
            title: _titleController.text.trim().isEmpty
                ? null
                : _titleController.text.trim(),
          );
      final recipeId = result['recipe_id'];
      final jobId = result['job_id'];
      if (recipeId is! String ||
          recipeId.isEmpty ||
          jobId is! String ||
          jobId.isEmpty) {
        throw const FormatException('The recipe response is missing an ID.');
      }
      if (mounted) context.go('/processing/$jobId');
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Submitting a recipe');
      if (mounted) {
        _showToast(strings.addRecipeSubmitFailed, BowlyFeedbackVariant.error);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showToast(String message, BowlyFeedbackVariant variant) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: BowlyToast(variant: variant, message: message),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  void _reportError(Object error, StackTrace stackTrace, String action) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'add recipe',
        context: ErrorDescription(action),
      ),
    );
  }
}
