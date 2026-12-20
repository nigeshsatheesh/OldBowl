import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' hide Step;

import '../../data/api_client.dart';
import '../../data/models/models.dart' hide RecipeStatus;
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_input.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/chat_bubble.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/sticker_card.dart';
import '../recipe_detail/recipe_detail_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({required this.recipeId, this.stepId, super.key});

  final String recipeId;
  final String? stepId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _imagePicker = ImagePicker();
  final List<_ChatEntry> _entries = [];

  Recipe? _recipe;
  String? _sessionId;
  String? _errorMessage;
  String? _successMessage;
  Future<void> Function()? _retryAction;
  bool _loadingRecipe = true;
  bool _busy = false;
  bool _retryActionManagesErrors = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRecipe());
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: OB.sand,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(strings, locale),
            Expanded(child: _buildConversation(strings)),
            _buildComposer(strings),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations strings, Locale locale) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
      child: Row(
        children: [
          _CircleAction(
            icon: Icons.arrow_back_rounded,
            tooltip: strings.backLabel,
            backgroundColor: OB.white,
            onPressed: _popWithRecipe,
          ),
          const SizedBox(width: 8),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: OB.sunshine,
              shape: BoxShape.circle,
              border: Border.all(color: OB.black, width: OB.outline),
              boxShadow: const [OB.buttonShadow],
            ),
            alignment: Alignment.center,
            child: const ExcludeSemantics(
              child: Text('🥣', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              strings.routeChatTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
          LangToggle(locale: locale, onChanged: _changeLanguage),
        ],
      ),
    );
  }

  Widget _buildConversation(AppLocalizations strings) {
    if (_loadingRecipe) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_recipe == null) {
      return _buildErrorContent(strings);
    }

    final itemCount =
        _entries.length +
        (_busy ? 1 : 0) +
        (_errorMessage == null ? 0 : 1) +
        (_successMessage == null ? 0 : 1);
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index < _entries.length) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildEntry(_entries[index], strings),
          );
        }

        var accessoryIndex = index - _entries.length;
        if (_busy) {
          if (accessoryIndex == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ChatBubble(
                role: ChatBubbleRole.assistant,
                text: strings.chatTyping,
              ),
            );
          }
          accessoryIndex--;
        }

        if (_errorMessage != null && accessoryIndex == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildErrorContent(strings),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: BowlyToast(
            variant: BowlyFeedbackVariant.success,
            message: _successMessage!,
          ),
        );
      },
    );
  }

  Widget _buildErrorContent(AppLocalizations strings) {
    final message = _errorMessage ?? strings.chatErrorMissingRecipe;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          BowlyToast(variant: BowlyFeedbackVariant.error, message: message),
          if (_retryAction != null) ...[
            const SizedBox(height: 12),
            BowlyButton(
              label: strings.retry,
              variant: BowlyButtonVariant.secondary,
              onPressed: _busy ? null : () => unawaited(_retry()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEntry(_ChatEntry entry, AppLocalizations strings) {
    switch (entry.kind) {
      case _ChatEntryKind.message:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChatBubble(
              role: entry.role ?? ChatBubbleRole.assistant,
              text: entry.isGreeting ? strings.chatGreeting : entry.text ?? '',
            ),
            if (entry.isGreeting || entry.quickReplies.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final quickReply
                      in entry.isGreeting
                          ? _initialQuickReplies(strings)
                          : entry.quickReplies)
                    PopChip(
                      label: quickReply.label,
                      selected: false,
                      onSelected: _busy
                          ? null
                          : (_) => _handleQuickReply(quickReply),
                    ),
                ],
              ),
            ],
          ],
        );
      case _ChatEntryKind.ingredientPicker:
        return _buildIngredientPicker(entry, strings);
      case _ChatEntryKind.customiseResult:
        return _buildCustomiseCard(entry, strings);
      case _ChatEntryKind.substitutionResult:
        return _buildSubstitutionCard(entry, strings);
      case _ChatEntryKind.photoResult:
        return _buildPhotoCard(entry, strings);
    }
  }

  Widget _buildIngredientPicker(_ChatEntry entry, AppLocalizations strings) {
    if (entry.ingredients.isEmpty) {
      return ChatBubble(
        role: ChatBubbleRole.assistant,
        text: strings.chatNoIngredients,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChatBubble(
          role: ChatBubbleRole.assistant,
          text: strings.chatChooseIngredient,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final ingredient in entry.ingredients)
              PopChip(
                label: _localized(ingredient.name, strings),
                selected: false,
                onSelected: _busy ? null : (_) => _chooseIngredient(ingredient),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomiseCard(_ChatEntry entry, AppLocalizations strings) {
    final result = entry.customiseResult!;
    return StickerCard(
      backgroundColor: OB.sunshineTint,
      tiltDegrees: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, color: OB.black),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.chatTasteTweakTitle,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final change in result.changes) ...[
            Text(
              strings.chatChangeAmount(
                _ingredientName(change.ingredientId, strings),
                _formatQuantity(change.from, strings),
                _formatQuantity(change.to, strings),
              ),
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              _localized(change.reason, strings),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OB.black),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              BowlyButton(
                label: strings.chatApply,
                onPressed: _busy ? null : () => _applyCustomise(entry),
              ),
              BowlyButton(
                label: strings.chatNotNow,
                variant: BowlyButtonVariant.ghost,
                onPressed: _busy ? null : () => _dismissResult(entry),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubstitutionCard(_ChatEntry entry, AppLocalizations strings) {
    final result = entry.substitutionResult!;
    final ingredient = entry.ingredient!;
    return StickerCard(
      backgroundColor: OB.lagoonTint,
      tiltDegrees: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz_rounded, color: OB.black),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.chatSubstitutionTitle(
                    _localized(ingredient.name, strings),
                  ),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (result.options.isEmpty)
            Text(
              strings.chatNoSubstitutions,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OB.black),
            ),
          for (final option in result.options) ...[
            Text(
              _localized(option.name, strings),
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
            ),
            Text(
              _formatQuantity(option.quantity, strings),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OB.black),
            ),
            Text(
              _localized(option.impact, strings),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OB.black),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: BowlyButton(
                label: strings.chatUseThis,
                variant: BowlyButtonVariant.secondary,
                onPressed: _busy
                    ? null
                    : () => _applySubstitution(entry, option),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotoCard(_ChatEntry entry, AppLocalizations strings) {
    final feedback = entry.photoFeedback!;
    final step = _matchedStep(feedback.matchedStepId);
    final onTrack = feedback.onTrack;
    final status = onTrack == true
        ? strings.chatPhotoStatusOnTrack
        : onTrack == false
        ? strings.chatPhotoStatusCheck
        : strings.chatPhotoStatusNotSure;
    final statusIcon = onTrack == true
        ? Icons.check_circle_rounded
        : onTrack == false
        ? Icons.warning_rounded
        : Icons.help_rounded;

    return StickerCard(
      backgroundColor: OB.seaTint,
      tiltDegrees: 0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPhotoThumbnail(entry.photoPath, strings),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: OB.white,
                    border: Border.all(color: OB.black, width: OB.outlineSmall),
                    borderRadius: BorderRadius.circular(OB.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: OB.black, size: 18),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          status,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: OB.black),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                for (final observation in feedback.observations)
                  Text(
                    _localized(observation, strings),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: OB.black),
                  ),
                if (feedback.advice != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _localized(feedback.advice!, strings),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: OB.black),
                  ),
                ],
                if (step != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${strings.chatMatchedStep}: ${_localized(step.text, strings)}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: OB.black),
                  ),
                  const SizedBox(height: 8),
                  BowlyButton(
                    label: strings.chatPhotoOpenStep,
                    variant: BowlyButtonVariant.ghost,
                    onPressed: () => context.push(
                      Uri(
                        path: '/cook/${_recipe!.id}',
                        queryParameters: {'step_id': step.id},
                      ).toString(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoThumbnail(String? path, AppLocalizations strings) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(OB.radiusInput),
      child: Container(
        width: 76,
        height: 88,
        decoration: BoxDecoration(
          color: OB.white,
          border: Border.all(color: OB.black, width: OB.outlineSmall),
          borderRadius: BorderRadius.circular(OB.radiusInput),
        ),
        child: path == null
            ? const Icon(Icons.photo_rounded, color: OB.black)
            : Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(
                    strings.chatPhotoUnavailable,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: OB.black),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildComposer(AppLocalizations strings) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 12),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: OB.white,
          border: Border.all(color: OB.black, width: OB.outline),
          borderRadius: BorderRadius.circular(OB.radiusCard),
          boxShadow: const [OB.cardShadow],
        ),
        child: Row(
          children: [
            _CircleAction(
              icon: Icons.photo_camera_outlined,
              tooltip: strings.chatPickPhoto,
              backgroundColor: OB.lagoon,
              onPressed: _busy || _recipe == null ? null : _selectPhoto,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: BowlyInput(
                controller: _messageController,
                hintText: strings.chatInputHint,
                onSubmitted: _sendText,
              ),
            ),
            const SizedBox(width: 8),
            _CircleAction(
              icon: Icons.send_rounded,
              tooltip: strings.chatSendMessage,
              backgroundColor: OB.sunshine,
              onPressed: _busy || _recipe == null
                  ? null
                  : () => unawaited(_sendText('')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadRecipe() async {
    try {
      final recipe = await ref
          .read(recipeRepositoryProvider)
          .getRecipe(widget.recipeId);
      if (!mounted) return;
      final strings = AppLocalizations.of(context)!;
      setState(() {
        _recipe = recipe;
        _loadingRecipe = false;
        _entries.add(
          _ChatEntry.message(
            role: ChatBubbleRole.assistant,
            text: strings.chatGreeting,
            isGreeting: true,
          ),
        );
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingRecipe = false;
        _errorMessage = _friendlyError(error, AppLocalizations.of(context)!);
        _retryAction = _loadRecipe;
      });
    }
  }

  List<_QuickReply> _initialQuickReplies(AppLocalizations strings) => [
    _QuickReply(
      label: strings.chatQuickMakeLessSweet,
      action: _QuickReplyAction.customise,
    ),
    _QuickReply(
      label: strings.chatQuickNoIngredient,
      action: _QuickReplyAction.substitution,
    ),
    _QuickReply(
      label: strings.chatQuickCheckDish,
      action: _QuickReplyAction.photo,
    ),
    _QuickReply(
      label: strings.chatQuickWhyStep,
      action: _QuickReplyAction.whyStep,
    ),
  ];

  Future<void> _handleQuickReply(_QuickReply quickReply) async {
    switch (quickReply.action) {
      case _QuickReplyAction.customise:
        await _requestCustomisation(quickReply.label);
      case _QuickReplyAction.substitution:
        _beginSubstitution(quickReply.label);
      case _QuickReplyAction.photo:
        await _selectPhoto();
      case _QuickReplyAction.whyStep:
      case _QuickReplyAction.chat:
        await _sendChatMessage(quickReply.label);
    }
  }

  Future<void> _sendText(String _) async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _busy) return;
    _messageController.clear();
    await _sendChatMessage(text);
  }

  Future<void> _sendChatMessage(String text) async {
    final recipe = _recipe;
    if (recipe == null || _busy) return;
    _addMessage(ChatBubbleRole.user, text);
    final strings = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;

    await _runRequest(() async {
      final step = _currentStep;
      final contextualMessage = step == null
          ? text
          : '$text\n\n${strings.chatCurrentStepContext(_localized(step.text, strings))}';
      final reply = await ref
          .read(recipeRepositoryProvider)
          .sendChat(
            recipe.id,
            message: contextualMessage,
            sessionId: _sessionId,
            language: language,
          );
      _sessionId = reply.sessionId;
      _addEntry(
        _ChatEntry.message(
          role: ChatBubbleRole.assistant,
          text: _localized(reply.reply, strings),
          quickReplies: reply.quickReplies
              .map(
                (quickReply) => _QuickReply(
                  label: _localized(quickReply, strings),
                  action: _QuickReplyAction.chat,
                ),
              )
              .toList(),
        ),
      );
    });
  }

  Future<void> _requestCustomisation(String preference) async {
    final recipe = _recipe;
    if (recipe == null || _busy) return;
    final strings = AppLocalizations.of(context)!;
    _addMessage(ChatBubbleRole.user, preference);

    await _runRequest(() async {
      final repository = ref.read(recipeRepositoryProvider);
      final progress = await repository.getProgress(recipe.id);
      final result = await repository.customise(
        recipe.id,
        preferencesText: preference,
        servings: progress.servings,
      );
      _addMessage(
        ChatBubbleRole.assistant,
        _localized(result.summary, strings),
      );
      _addEntry(_ChatEntry.customiseResult(result));
    });
  }

  void _beginSubstitution(String label) {
    final recipe = _recipe;
    if (recipe == null) return;
    _addMessage(ChatBubbleRole.user, label);
    _addEntry(_ChatEntry.ingredientPicker(recipe.ingredients));
  }

  Future<void> _chooseIngredient(Ingredient ingredient) async {
    final recipe = _recipe;
    if (recipe == null || _busy) return;
    _removeEntriesWhere(
      (entry) => entry.kind == _ChatEntryKind.ingredientPicker,
    );
    final strings = AppLocalizations.of(context)!;
    final reason = strings.chatNoIngredientFor(
      _localized(ingredient.name, strings),
    );
    _addMessage(ChatBubbleRole.user, reason);

    await _runRequest(() async {
      final result = await ref
          .read(recipeRepositoryProvider)
          .getSubstitutions(
            recipe.id,
            ingredientId: ingredient.id,
            reason: reason,
          );
      _addEntry(_ChatEntry.substitutionResult(ingredient, result));
    });
  }

  Future<void> _selectPhoto() async {
    if (_busy) return;
    final strings = AppLocalizations.of(context)!;
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: OB.sand,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: StickerCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.chatPhotoSourceTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: OB.black,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  BowlyButton(
                    label: strings.chatTakePhoto,
                    variant: BowlyButtonVariant.secondary,
                    onPressed: () => Navigator.pop(context, ImageSource.camera),
                  ),
                  const SizedBox(height: 8),
                  BowlyButton(
                    label: strings.chatChooseGallery,
                    onPressed: () =>
                        Navigator.pop(context, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (source == null) return;
      final image = await _imagePicker.pickImage(source: source);
      if (image == null || !mounted) return;

      _addMessage(ChatBubbleRole.user, strings.chatPhotoSent);
      await _sendPhoto(image.path);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error is ApiException
            ? _friendlyError(error, strings)
            : strings.chatPhotoPickFailed;
        _retryAction = _selectPhoto;
        _retryActionManagesErrors = true;
      });
      _scrollToBottom();
    }
  }

  Future<void> _sendPhoto(String photoPath) async {
    final recipe = _recipe;
    if (recipe == null || _busy) return;
    final strings = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;

    await _runRequest(() async {
      final step = _currentStep;
      final message = step == null
          ? strings.chatPhotoSent
          : '${strings.chatPhotoSent}\n\n${strings.chatCurrentStepContext(_localized(step.text, strings))}';
      final reply = await ref
          .read(recipeRepositoryProvider)
          .sendChat(
            recipe.id,
            message: message,
            sessionId: _sessionId,
            photoPath: photoPath,
            language: language,
          );
      _sessionId = reply.sessionId;
      _addEntry(
        _ChatEntry.message(
          role: ChatBubbleRole.assistant,
          text: _localized(reply.reply, strings),
          quickReplies: reply.quickReplies
              .map(
                (quickReply) => _QuickReply(
                  label: _localized(quickReply, strings),
                  action: _QuickReplyAction.chat,
                ),
              )
              .toList(),
        ),
      );
      if (reply.photoFeedback != null) {
        _addEntry(_ChatEntry.photoResult(photoPath, reply.photoFeedback!));
      }
    });
  }

  Future<void> _applyCustomise(_ChatEntry entry) async {
    final recipe = _recipe;
    final result = entry.customiseResult;
    if (recipe == null || result == null || _busy) return;
    final successMessage = AppLocalizations.of(context)!.chatChangesApplied;

    await _runRequest(() async {
      final patches = <JsonMap>[];
      for (final change in result.changes) {
        final ingredient = _ingredient(change.ingredientId);
        if (ingredient == null || change.to == null) continue;
        patches.add({
          'id': ingredient.id,
          'quantity': change.to!.toJson(),
          'name': ingredient.name.toJson(),
          'note': ingredient.note?.toJson(),
        });
      }
      if (patches.isEmpty) {
        throw StateError(
          'The taste suggestion did not contain applicable changes.',
        );
      }

      final updated = await ref.read(recipeRepositoryProvider).patchRecipe(
        recipe.id,
        {'ingredients': patches},
      );
      _replaceRecipe(updated);
      _removeEntry(entry);
      _showSuccess(successMessage);
    });
  }

  Future<void> _applySubstitution(
    _ChatEntry entry,
    SubstitutionOption option,
  ) async {
    final recipe = _recipe;
    final ingredient = entry.ingredient;
    if (recipe == null || ingredient == null || _busy) return;
    final successMessage = AppLocalizations.of(context)!.chatChangesApplied;

    await _runRequest(() async {
      final updated = await ref.read(recipeRepositoryProvider).patchRecipe(
        recipe.id,
        {
          'ingredients': [
            {
              'id': ingredient.id,
              'quantity': option.quantity.toJson(),
              'name': option.name.toJson(),
              'note': option.impact.toJson(),
            },
          ],
        },
      );
      _replaceRecipe(updated);
      _removeEntry(entry);
      _showSuccess(successMessage);
    });
  }

  void _dismissResult(_ChatEntry entry) {
    _removeEntry(entry);
    _addMessage(
      ChatBubbleRole.assistant,
      AppLocalizations.of(context)!.chatNotNowAck,
    );
  }

  Future<void> _runRequest(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
      _successMessage = null;
      _retryAction = action;
      _retryActionManagesErrors = false;
    });
    _scrollToBottom();
    try {
      await action();
      if (mounted) {
        setState(() {
          _errorMessage = null;
          _retryAction = null;
          _retryActionManagesErrors = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = _friendlyError(error, AppLocalizations.of(context)!);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _retry() async {
    final action = _retryAction;
    if (action == null) return;
    if (_recipe == null) {
      setState(() {
        _loadingRecipe = true;
        _errorMessage = null;
      });
      await action();
    } else if (_retryActionManagesErrors) {
      setState(() => _errorMessage = null);
      await action();
    } else {
      await _runRequest(action);
    }
  }

  Future<void> _changeLanguage(String languageCode) async {
    ref.read(localeProvider.notifier).setLanguage(languageCode);
    try {
      await _persistLanguage(languageCode);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _friendlyError(error, AppLocalizations.of(context)!);
        _retryAction = () => _persistLanguage(languageCode);
        _retryActionManagesErrors = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _persistLanguage(String languageCode) async {
    final repository = ref.read(recipeRepositoryProvider);
    final user = await repository.getUser();
    await repository.putUser(
      User(
        id: user.id,
        language: languageCode,
        preferences: user.preferences,
        createdAt: user.createdAt,
        updatedAt: user.updatedAt,
      ),
    );
  }

  void _popWithRecipe() {
    final recipe = _recipe;
    if (context.canPop()) {
      context.pop(recipe);
    } else {
      context.go('/home');
    }
  }

  void _replaceRecipe(Recipe recipe) {
    setState(() => _recipe = recipe);
    ref.invalidate(recipeDetailProvider(widget.recipeId));
  }

  void _addMessage(ChatBubbleRole role, String text) {
    _addEntry(_ChatEntry.message(role: role, text: text));
  }

  void _addEntry(_ChatEntry entry) {
    if (!mounted) return;
    setState(() {
      _entries.add(entry);
      _errorMessage = null;
      _successMessage = null;
    });
    _scrollToBottom();
  }

  void _removeEntry(_ChatEntry entry) {
    if (!mounted) return;
    setState(() => _entries.remove(entry));
  }

  void _removeEntriesWhere(bool Function(_ChatEntry) test) {
    if (!mounted) return;
    setState(() => _entries.removeWhere(test));
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    setState(() {
      _successMessage = message;
      _errorMessage = null;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  String _friendlyError(Object error, AppLocalizations strings) {
    if (error is ApiException) {
      if (error.statusCode == 404) return strings.chatErrorMissingRecipe;
      if (error.code == 'NETWORK_ERROR') return strings.chatErrorNetwork;
    }
    return strings.chatErrorGeneric;
  }

  String _localized(LocalizedText text, AppLocalizations strings) {
    final isHindi = strings.localeName.startsWith('hi');
    final selected = isHindi ? text.hi : text.en;
    return selected ?? text.en ?? text.hi ?? '';
  }

  Ingredient? _ingredient(String id) {
    for (final ingredient in _recipe?.ingredients ?? const <Ingredient>[]) {
      if (ingredient.id == id) return ingredient;
    }
    return null;
  }

  String _ingredientName(String id, AppLocalizations strings) {
    final ingredient = _ingredient(id);
    return ingredient == null
        ? strings.chatUnknownIngredient
        : _localized(ingredient.name, strings);
  }

  Step? _matchedStep(String? id) {
    if (id == null) return null;
    for (final step in _recipe?.steps ?? const <Step>[]) {
      if (step.id == id) return step;
    }
    return null;
  }

  Step? get _currentStep => _matchedStep(widget.stepId);

  String _formatQuantity(Quantity? quantity, AppLocalizations strings) {
    if (quantity == null ||
        quantity.value == null ||
        quantity.qualifier == Qualifier.vague ||
        quantity.qualifier == Qualifier.missing ||
        quantity.unit == Unit.to_taste) {
      return strings.toTaste;
    }

    final rawNumber = _formatNumber(quantity.value!);
    final number = quantity.qualifier == Qualifier.approx
        ? strings.approximateQuantity(rawNumber)
        : rawNumber;
    final unit = switch (quantity.unit) {
      Unit.tsp => strings.unitTsp,
      Unit.tbsp => strings.unitTbsp,
      Unit.cup => strings.unitCup,
      Unit.ml => strings.unitMl,
      Unit.l => strings.unitL,
      Unit.g => strings.unitG,
      Unit.kg => strings.unitKg,
      Unit.piece => strings.unitPiece,
      Unit.pinch => strings.unitPinch,
      Unit.handful => strings.unitHandful,
      Unit.to_taste => strings.toTaste,
      Unit.other => strings.unitOther,
    };
    return '$number $unit';
  }

  String _formatNumber(num value) {
    final whole = value.floor();
    final fraction = value - whole;
    final fractionText = switch (fraction) {
      _ when (fraction - 0.5).abs() < 0.002 => '½',
      _ when (fraction - 0.25).abs() < 0.002 => '¼',
      _ when (fraction - 0.75).abs() < 0.002 => '¾',
      _ when (fraction - (1 / 3)).abs() < 0.002 => '⅓',
      _ => null,
    };
    if (fractionText != null) {
      return whole == 0 ? fractionText : '$whole$fractionText';
    }
    if (fraction < 0.002) return whole.toString();
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

enum _ChatEntryKind {
  message,
  ingredientPicker,
  customiseResult,
  substitutionResult,
  photoResult,
}

class _ChatEntry {
  const _ChatEntry.message({
    required this.role,
    required this.text,
    this.quickReplies = const [],
    this.isGreeting = false,
  }) : kind = _ChatEntryKind.message,
       ingredients = const [],
       customiseResult = null,
       ingredient = null,
       substitutionResult = null,
       photoPath = null,
       photoFeedback = null;

  const _ChatEntry.ingredientPicker(this.ingredients)
    : kind = _ChatEntryKind.ingredientPicker,
      role = null,
      text = null,
      quickReplies = const [],
      isGreeting = false,
      customiseResult = null,
      ingredient = null,
      substitutionResult = null,
      photoPath = null,
      photoFeedback = null;

  const _ChatEntry.customiseResult(this.customiseResult)
    : kind = _ChatEntryKind.customiseResult,
      role = null,
      text = null,
      quickReplies = const [],
      isGreeting = false,
      ingredients = const [],
      ingredient = null,
      substitutionResult = null,
      photoPath = null,
      photoFeedback = null;

  const _ChatEntry.substitutionResult(this.ingredient, this.substitutionResult)
    : kind = _ChatEntryKind.substitutionResult,
      role = null,
      text = null,
      quickReplies = const [],
      isGreeting = false,
      ingredients = const [],
      customiseResult = null,
      photoPath = null,
      photoFeedback = null;

  const _ChatEntry.photoResult(this.photoPath, this.photoFeedback)
    : kind = _ChatEntryKind.photoResult,
      role = null,
      text = null,
      quickReplies = const [],
      isGreeting = false,
      ingredients = const [],
      customiseResult = null,
      ingredient = null,
      substitutionResult = null;

  final _ChatEntryKind kind;
  final ChatBubbleRole? role;
  final String? text;
  final List<_QuickReply> quickReplies;
  final bool isGreeting;
  final List<Ingredient> ingredients;
  final CustomiseResult? customiseResult;
  final Ingredient? ingredient;
  final SubstitutionResult? substitutionResult;
  final String? photoPath;
  final PhotoFeedback? photoFeedback;
}

enum _QuickReplyAction { customise, substitution, photo, whyStep, chat }

class _QuickReply {
  const _QuickReply({required this.label, required this.action});

  final String label;
  final _QuickReplyAction action;
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: enabled ? backgroundColor : OB.white,
                shape: BoxShape.circle,
                border: Border.all(color: OB.black, width: OB.outline),
                boxShadow: const [OB.buttonShadow],
              ),
              child: Icon(icon, color: OB.black, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}
