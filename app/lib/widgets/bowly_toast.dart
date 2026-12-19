import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

enum BowlyFeedbackVariant { success, warning, error, info }

extension BowlyFeedbackVariantPresentation on BowlyFeedbackVariant {
  Color get backgroundColor => switch (this) {
    BowlyFeedbackVariant.success => OB.lagoon,
    BowlyFeedbackVariant.warning => OB.sunshine,
    BowlyFeedbackVariant.error => OB.coral,
    BowlyFeedbackVariant.info => OB.seaTint,
  };

  IconData get icon => switch (this) {
    BowlyFeedbackVariant.success => Icons.check_circle_rounded,
    BowlyFeedbackVariant.warning => Icons.front_hand_rounded,
    BowlyFeedbackVariant.error => Icons.warning_rounded,
    BowlyFeedbackVariant.info => Icons.info_rounded,
  };

  String label(AppLocalizations strings) => switch (this) {
    BowlyFeedbackVariant.success => strings.feedbackSuccess,
    BowlyFeedbackVariant.warning => strings.feedbackWarning,
    BowlyFeedbackVariant.error => strings.feedbackError,
    BowlyFeedbackVariant.info => strings.feedbackInfo,
  };
}

class BowlyToast extends StatelessWidget {
  const BowlyToast({required this.variant, required this.message, super.key});

  final BowlyFeedbackVariant variant;
  final String message;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: variant.backgroundColor,
        border: Border.all(color: OB.black, width: OB.outline),
        borderRadius: BorderRadius.circular(OB.radiusCard),
        boxShadow: const [OB.cardShadow],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(variant.icon, color: OB.black, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  variant.label(strings),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: OB.black),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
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
}
