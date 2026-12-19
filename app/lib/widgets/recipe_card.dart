import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import 'sticker_card.dart';

enum RecipeStatus {
  processing,
  needsReview,
  ready,
  failed;

  String get wireValue => switch (this) {
    RecipeStatus.processing => 'processing',
    RecipeStatus.needsReview => 'needs_review',
    RecipeStatus.ready => 'ready',
    RecipeStatus.failed => 'failed',
  };

  static RecipeStatus fromWireValue(String value) => switch (value) {
    'processing' => RecipeStatus.processing,
    'needs_review' => RecipeStatus.needsReview,
    'ready' => RecipeStatus.ready,
    'failed' => RecipeStatus.failed,
    _ => throw ArgumentError.value(value, 'value', 'Unknown RecipeStatus'),
  };
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    required this.title,
    required this.status,
    required this.thumbnail,
    this.tintIndex = 0,
    this.tiltDegrees = 0,
    super.key,
  }) : assert(tiltDegrees >= -1.5 && tiltDegrees <= 1.5);

  final Map<String, String?> title;
  final RecipeStatus status;
  final Widget thumbnail;
  final int tintIndex;
  final double tiltDegrees;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final localizedTitle = title[languageCode] ?? title['en'] ?? '';
    final surfaces = [OB.sunshineTint, OB.lagoonTint, OB.coralTint];
    final tint =
        surfaces[(tintIndex % surfaces.length + surfaces.length) %
            surfaces.length];

    return StickerCard(
      backgroundColor: tint,
      tiltDegrees: tiltDegrees,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: OB.white,
              border: Border.all(color: OB.black, width: OB.outlineSmall),
              borderRadius: BorderRadius.circular(OB.radiusInput),
            ),
            alignment: Alignment.center,
            child: ExcludeSemantics(child: thumbnail),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedTitle,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: OB.black),
                ),
                const SizedBox(height: 8),
                _RecipeStatusBadge(status: status, strings: strings),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeStatusBadge extends StatelessWidget {
  const _RecipeStatusBadge({required this.status, required this.strings});

  final RecipeStatus status;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (status) {
      RecipeStatus.ready => OB.lagoon,
      RecipeStatus.needsReview => OB.sunshine,
      RecipeStatus.processing => OB.white,
      RecipeStatus.failed => OB.coral,
    };
    final label = switch (status) {
      RecipeStatus.ready => strings.recipeReady,
      RecipeStatus.needsReview => strings.recipeNeedsInput,
      RecipeStatus.processing => strings.recipeCooking,
      RecipeStatus.failed => strings.recipeFailed,
    };
    final IconData? icon = switch (status) {
      RecipeStatus.ready => Icons.check_circle_rounded,
      RecipeStatus.needsReview => Icons.front_hand_rounded,
      RecipeStatus.processing => null,
      RecipeStatus.failed => Icons.warning_rounded,
    };

    return Semantics(
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: OB.black, width: OB.outlineSmall),
          borderRadius: BorderRadius.circular(OB.radiusPill),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status == RecipeStatus.processing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(OB.black),
                    backgroundColor: OB.white,
                  ),
                )
              else
                Icon(icon, size: 18, color: OB.black),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: OB.black),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
