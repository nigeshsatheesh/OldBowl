import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

class AssumedBadge extends StatelessWidget {
  const AssumedBadge({required this.onEditBaseline, super.key});

  final VoidCallback onEditBaseline;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: OB.sunshineTint,
            border: Border.all(color: OB.black, width: OB.outlineSmall),
            borderRadius: BorderRadius.circular(OB.radiusPill),
          ),
          child: Text(
            strings.assumed,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: OB.black),
          ),
        ),
        Semantics(
          link: true,
          label: strings.editBaseline,
          child: InkWell(
            onTap: onEditBaseline,
            borderRadius: BorderRadius.circular(OB.radiusPill),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    strings.editBaseline,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: OB.black,
                      decoration: TextDecoration.underline,
                      decorationColor: OB.black,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
