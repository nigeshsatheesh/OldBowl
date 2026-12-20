import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import 'sticker_card.dart';

class ChecklistTile extends StatelessWidget {
  const ChecklistTile({
    required this.name,
    required this.quantity,
    required this.completed,
    required this.onCompletedChanged,
    this.onEdit,
    super.key,
  });

  final String name;
  final Widget quantity;
  final bool completed;
  final ValueChanged<bool> onCompletedChanged;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final animationDuration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 320);
    final checkLabel = completed
        ? strings.markIngredientIncomplete(name)
        : strings.markIngredientComplete(name);

    return StickerCard(
      backgroundColor: completed ? OB.lagoon : OB.white,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 4, 8),
      child: Row(
        children: [
          Semantics(
            button: true,
            checked: completed,
            label: checkLabel,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const ValueKey('checklist-toggle'),
                onTap: () => onCompletedChanged(!completed),
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: completed ? OB.lagoon : OB.white,
                        border: Border.all(color: OB.black, width: OB.outline),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: AnimatedScale(
                        scale: completed ? 1 : 0.4,
                        duration: animationDuration,
                        curve: Curves.elasticOut,
                        child: completed
                            ? const Icon(
                                Icons.check_rounded,
                                size: 22,
                                color: OB.black,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: OB.black,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: completed ? OB.textSecondary : OB.black,
                  ),
                ),
                DefaultTextStyle(
                  style: TextStyle(
                    color: OB.black,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: completed ? OB.textSecondary : OB.black,
                  ),
                  child: quantity,
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: strings.editIngredient,
              onPressed: onEdit,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              color: OB.black,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
    );
  }
}
