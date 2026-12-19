import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import 'bowly_toast.dart';

class BowlyDialog extends StatelessWidget {
  const BowlyDialog({
    required this.variant,
    required this.title,
    required this.message,
    super.key,
  });

  final BowlyFeedbackVariant variant;
  final String title;
  final String message;

  static Future<T?> show<T>({
    required BuildContext context,
    required BowlyFeedbackVariant variant,
    required String title,
    required String message,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) =>
          BowlyDialog(variant: variant, title: title, message: message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: variant.backgroundColor,
          border: Border.all(color: OB.black, width: OB.outline),
          borderRadius: BorderRadius.circular(OB.radiusCard),
          boxShadow: const [OB.cardShadow],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(variant.icon, color: OB.black, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    variant.label(strings),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: OB.black),
                  ),
                ),
                IconButton(
                  tooltip: strings.closeLabel,
                  onPressed: () => Navigator.of(context).pop(),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  color: OB.black,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: OB.black),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: OB.black),
            ),
          ],
        ),
      ),
    );
  }
}
