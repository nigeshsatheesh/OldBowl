import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../data/recipe_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/bowly_input.dart';
import '../../widgets/bowly_nav_bar.dart';
import '../../widgets/bowly_toast.dart';
import '../../widgets/lang_toggle.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/sticker_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _levels = ['low', 'medium', 'high'];

  final TextEditingController _tasteTextController = TextEditingController();
  final TextEditingController _avoidController = TextEditingController();
  Timer? _saveTimer;
  User? _user;
  String _language = 'en';
  String? _sweetness;
  String? _spice;
  List<String> _avoidTags = [];
  bool _loading = true;
  bool _loadFailed = false;
  bool _saving = false;
  bool _saveQueued = false;
  String? _feedbackMessage;
  BowlyFeedbackVariant? _feedbackVariant;

  @override
  void initState() {
    super.initState();
    unawaited(_loadUser());
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _tasteTextController.dispose();
    _avoidController.dispose();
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
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: OB.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: OB.black, width: OB.outline),
                      boxShadow: const [OB.buttonShadow],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.soup_kitchen_rounded,
                      size: 23,
                      color: OB.black,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.routeSettingsTitle,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: OB.black,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        Text(
                          strings.settingsHeaderSubtitle,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: OB.black),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  LangToggle(
                    locale: locale,
                    onChanged: (language) {
                      unawaited(_changeLanguage(language));
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: OB.black,
                        semanticsLabel: strings.settingsLoading,
                      ),
                    )
                  : _loadFailed
                  ? _buildLoadFailure(strings)
                  : _buildSettings(strings),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 12),
              child: BowlyNavBar(
                onMyBowl: () => context.go('/home'),
                onAdd: () => context.push('/add'),
                onSettings: () => context.go('/settings'),
                activeItem: BowlyNavItem.settings,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadFailure(AppLocalizations strings) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BowlyToast(
            variant: BowlyFeedbackVariant.error,
            message: strings.settingsLoadFailed,
          ),
          const SizedBox(height: 20),
          BowlyButton(
            label: strings.retry,
            onPressed: _loading ? null : _loadUser,
          ),
        ],
      ),
    );
  }

  Widget _buildSettings(AppLocalizations strings) {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_feedbackMessage != null && _feedbackVariant != null) ...[
            BowlyToast(variant: _feedbackVariant!, message: _feedbackMessage!),
            const SizedBox(height: 16),
          ],
          _buildLanguageTile(strings),
          const SizedBox(height: 10),
          _buildTasteTile(strings),
          const SizedBox(height: 10),
          _buildAboutTile(strings),
        ],
      ),
    );
  }

  Widget _buildLanguageTile(AppLocalizations strings) {
    return StickerCard(
      key: const ValueKey('settings-language-card'),
      backgroundColor: OB.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            strings.settingsLanguageTitle,
            Icons.translate_rounded,
            OB.sunshineTint,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: BowlyButton(
                  key: const ValueKey('settings-language-en'),
                  label: strings.englishLanguage,
                  variant: _language == 'en'
                      ? BowlyButtonVariant.primary
                      : BowlyButtonVariant.ghost,
                  onPressed: _saving
                      ? null
                      : () => unawaited(_changeLanguage('en')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BowlyButton(
                  key: const ValueKey('settings-language-hi'),
                  label: strings.hindiLanguage,
                  variant: _language == 'hi'
                      ? BowlyButtonVariant.primary
                      : BowlyButtonVariant.ghost,
                  onPressed: _saving
                      ? null
                      : () => unawaited(_changeLanguage('hi')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTasteTile(AppLocalizations strings) {
    return StickerCard(
      key: const ValueKey('settings-taste-card'),
      backgroundColor: OB.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(
            strings.settingsTasteTitle,
            Icons.tune_rounded,
            OB.lagoonTint,
          ),
          const SizedBox(height: 10),
          Text(
            strings.settingsTasteTextLabel,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: OB.black),
          ),
          const SizedBox(height: 8),
          BowlyInput(
            key: const ValueKey('settings-taste-text'),
            controller: _tasteTextController,
            hintText: strings.settingsTasteTextHint,
            onChanged: (_) => _onTasteTextChanged(),
          ),
          const SizedBox(height: 12),
          _buildPreferenceSlider(
            title: strings.settingsSweetness,
            value: _sweetness,
            emoji: '🍬',
            sliderColor: OB.sunshine,
            iconColor: OB.sunshineTint,
            lowLabel: strings.settingsLevelMild,
            strings: strings,
            onChanged: (value) => _updateSlider(sweetness: value),
          ),
          const SizedBox(height: 6),
          _buildPreferenceSlider(
            title: strings.settingsSpice,
            value: _spice,
            emoji: '🌶️',
            sliderColor: OB.lagoon,
            iconColor: OB.lagoonTint,
            lowLabel: strings.settingsLevelLow,
            strings: strings,
            onChanged: (value) => _updateSlider(spice: value),
          ),
          const SizedBox(height: 10),
          Text(
            strings.settingsAvoidTitle,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: OB.black),
          ),
          if (_avoidTags.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in _avoidTags)
                  PopChip(
                    label: '${_displayTag(tag)} ×',
                    selected: true,
                    selectedColor: OB.lagoonTint,
                    showSelectedIcon: false,
                    onSelected: _saving
                        ? null
                        : (selected) {
                            if (!selected) _removeAvoidTag(tag);
                          },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: BowlyInput(
                  key: const ValueKey('settings-avoid-input'),
                  controller: _avoidController,
                  hintText: strings.settingsAvoidHint,
                  onSubmitted: _addAvoidTag,
                ),
              ),
              const SizedBox(width: 8),
              BowlyButton(
                label: strings.settingsAddTag,
                variant: BowlyButtonVariant.secondary,
                onPressed: _saving
                    ? null
                    : () => _addAvoidTag(_avoidController.text),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceSlider({
    required String title,
    required String? value,
    required String emoji,
    required Color sliderColor,
    required Color iconColor,
    required String lowLabel,
    required AppLocalizations strings,
    required ValueChanged<String> onChanged,
  }) {
    final index = _levels.indexOf(value ?? 'medium');
    final normalizedIndex = index < 0 ? 1 : index;
    final valueLabel = value == null
        ? strings.settingsLevelUnset
        : normalizedIndex == 0
        ? lowLabel
        : _levelLabel(strings, _levels[normalizedIndex]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: OB.black),
              ),
            ),
            Text(
              valueLabel,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OB.black, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: OB.white,
                  inactiveTrackColor: OB.white,
                  trackHeight: 8,
                  trackShape: const _OutlinedSliderTrackShape(),
                  thumbColor: sliderColor,
                  thumbShape: _OutlinedSliderThumbShape(color: sliderColor),
                  overlayColor: iconColor,
                  valueIndicatorColor: OB.sunshine,
                ),
                child: Slider(
                  value: normalizedIndex.toDouble(),
                  min: 0,
                  max: 2,
                  divisions: 2,
                  label: valueLabel,
                  semanticFormatterCallback: (_) =>
                      strings.settingsSliderValue(title, valueLabel),
                  onChanged: _saving
                      ? null
                      : (newValue) {
                          onChanged(_levels[newValue.round()]);
                        },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
                border: Border.all(color: OB.black, width: OB.outlineSmall),
                boxShadow: const [OB.buttonShadow],
              ),
              alignment: Alignment.center,
              child: ExcludeSemantics(
                child: Text(emoji, style: const TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAboutTile(AppLocalizations strings) {
    return StickerCard(
      key: const ValueKey('settings-about-card'),
      backgroundColor: OB.white,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: OB.sunshine,
              shape: BoxShape.circle,
              border: Border.all(color: OB.black, width: OB.outline),
              boxShadow: const [OB.buttonShadow],
            ),
            alignment: Alignment.center,
            child: const ExcludeSemantics(
              child: Icon(Icons.waving_hand_rounded, size: 31, color: OB.black),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.settingsAboutTitle,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: OB.black),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.welcomeTagline,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: OB.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon, Color backgroundColor) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(color: OB.black, width: OB.outlineSmall),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: OB.black, size: 17),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: OB.black, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  String _levelLabel(AppLocalizations strings, String level) => switch (level) {
    'low' => strings.settingsLevelLow,
    'high' => strings.settingsLevelHigh,
    _ => strings.settingsLevelMedium,
  };

  String _displayTag(String tag) {
    final characters = tag.runes.toList();
    if (characters.isEmpty) return tag;
    return '${String.fromCharCode(characters.first).toUpperCase()}'
        '${String.fromCharCodes(characters.skip(1))}';
  }

  void _onTasteTextChanged() {
    setState(() {
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    _schedulePreferenceSave();
  }

  void _updateSlider({String? sweetness, String? spice}) {
    setState(() {
      if (sweetness != null) _sweetness = sweetness;
      if (spice != null) _spice = spice;
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    _schedulePreferenceSave();
  }

  void _schedulePreferenceSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(
      const Duration(milliseconds: 450),
      () => unawaited(_saveUser()),
    );
  }

  Future<void> _loadUser() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    try {
      final user = await ref.read(recipeRepositoryProvider).getUser();
      if (!mounted) return;
      setState(() {
        _user = user;
        _language = user.language;
        _tasteTextController.text = user.preferences.tasteText ?? '';
        _sweetness = user.preferences.sweetness;
        _spice = user.preferences.spice;
        _avoidTags = List.of(user.preferences.avoid);
        _loadFailed = false;
      });
      ref.read(localeProvider.notifier).setLanguage(user.language);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Loading settings');
      if (mounted) {
        setState(() {
          _loadFailed = true;
          _feedbackMessage = AppLocalizations.of(context)!.settingsLoadFailed;
          _feedbackVariant = BowlyFeedbackVariant.error;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeLanguage(String language) async {
    if (_loading || _saving || language == _language) return;
    _saveTimer?.cancel();
    ref.read(localeProvider.notifier).setLanguage(language);
    setState(() {
      _language = language;
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    if (_user != null) await _saveUser(language: language);
  }

  Future<void> _saveUser({String? language}) async {
    final currentUser = _user;
    if (currentUser == null) return;
    if (_saving) {
      _saveQueued = true;
      return;
    }

    setState(() {
      _saving = true;
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    try {
      final savedUser = await ref
          .read(recipeRepositoryProvider)
          .putUser(
            User(
              id: currentUser.id,
              language: language ?? _language,
              preferences: UserPreferences(
                tasteText: _tasteTextController.text.trim().isEmpty
                    ? null
                    : _tasteTextController.text.trim(),
                sweetness: _sweetness,
                spice: _spice,
                avoid: List.unmodifiable(_avoidTags),
              ),
              createdAt: currentUser.createdAt,
              updatedAt: currentUser.updatedAt,
            ),
          );
      if (!mounted) return;
      setState(() {
        _user = savedUser;
        _feedbackMessage = AppLocalizations.of(context)!.settingsSaved;
        _feedbackVariant = BowlyFeedbackVariant.success;
      });
    } catch (error, stackTrace) {
      _reportError(error, stackTrace, 'Saving settings');
      if (mounted) {
        setState(() {
          _feedbackMessage = AppLocalizations.of(context)!.settingsSaveFailed;
          _feedbackVariant = BowlyFeedbackVariant.error;
        });
      }
    } finally {
      final saveQueued = _saveQueued;
      _saveQueued = false;
      if (mounted) setState(() => _saving = false);
      if (saveQueued && mounted) unawaited(_saveUser());
    }
  }

  void _addAvoidTag(String value) {
    final tag = value.trim();
    if (tag.isEmpty ||
        _avoidTags.any((item) => item.toLowerCase() == tag.toLowerCase())) {
      return;
    }
    setState(() {
      _avoidTags = [..._avoidTags, tag];
      _avoidController.clear();
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    _schedulePreferenceSave();
  }

  void _removeAvoidTag(String tag) {
    setState(() {
      _avoidTags = _avoidTags.where((item) => item != tag).toList();
      _feedbackMessage = null;
      _feedbackVariant = null;
    });
    _schedulePreferenceSave();
  }

  void _reportError(Object error, StackTrace stackTrace, String action) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'settings',
        context: ErrorDescription(action),
      ),
    );
  }
}

class _OutlinedSliderTrackShape extends RoundedRectSliderTrackShape {
  const _OutlinedSliderTrackShape();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    required TextDirection textDirection,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      thumbCenter: thumbCenter,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
      textDirection: textDirection,
      secondaryOffset: secondaryOffset,
      additionalActiveTrackHeight: additionalActiveTrackHeight,
    );
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final paint = Paint()
      ..color = OB.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = OB.outlineSmall;
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(OB.outlineSmall / 2),
        Radius.circular(rect.height / 2),
      ),
      paint,
    );
  }
}

class _OutlinedSliderThumbShape extends SliderComponentShape {
  const _OutlinedSliderThumbShape({required this.color});

  final Color color;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(10);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas
      ..drawCircle(center, 10, Paint()..color = OB.black)
      ..drawCircle(center, 8, Paint()..color = color);
  }
}
