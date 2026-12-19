import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

class VagueBadge extends StatelessWidget {
  const VagueBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.adjustToTaste;

    return Semantics(
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: OB.sunshineTint,
          border: Border.all(color: OB.black, width: OB.outlineSmall),
          borderRadius: BorderRadius.circular(OB.radiusPill),
          boxShadow: const [OB.buttonShadow],
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🤏', style: TextStyle(fontSize: 16)),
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
