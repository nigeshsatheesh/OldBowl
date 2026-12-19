import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'sticker_card.dart';

enum CueType { visual, smell, sound, texture, time, other }

class CueSticker extends StatelessWidget {
  const CueSticker({required this.cue, this.cueType, super.key});

  final Map<String, String?>? cue;
  final CueType? cueType;

  @override
  Widget build(BuildContext context) {
    final localizedCue = _localizedCue(context);
    if (localizedCue == null || localizedCue.isEmpty) {
      return const SizedBox.shrink();
    }

    return Semantics(
      label: localizedCue,
      child: ExcludeSemantics(
        child: StickerCard(
          backgroundColor: OB.sunshineTint,
          tiltDegrees: 1.2,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CueSymbol(type: cueType ?? CueType.other),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  localizedCue,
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

  String? _localizedCue(BuildContext context) {
    final cue = this.cue;
    if (cue == null) {
      return null;
    }
    final languageCode = Localizations.localeOf(context).languageCode;
    final localized = cue[languageCode];
    if (localized != null && localized.isNotEmpty) {
      return localized;
    }
    final english = cue['en'];
    if (english != null && english.isNotEmpty) {
      return english;
    }
    for (final translation in cue.values) {
      if (translation != null && translation.isNotEmpty) {
        return translation;
      }
    }
    return null;
  }
}

class _CueSymbol extends StatelessWidget {
  const _CueSymbol({required this.type});

  final CueType type;

  @override
  Widget build(BuildContext context) {
    final symbol = switch (type) {
      CueType.visual => '👀',
      CueType.smell => '👃',
      CueType.sound => '👂',
      CueType.texture => '✋',
      CueType.time => '⏱',
      CueType.other => null,
    };

    if (symbol == null) {
      return const Icon(Icons.info_outline_rounded, size: 24, color: OB.black);
    }
    return Text(symbol, style: const TextStyle(fontSize: 24, height: 1));
  }
}
