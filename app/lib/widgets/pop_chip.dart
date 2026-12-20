import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class PopChip extends StatelessWidget {
  const PopChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedColor = OB.lagoon,
    this.showSelectedIcon = true,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Color selectedColor;
  final bool showSelectedIcon;

  @override
  Widget build(BuildContext context) {
    final enabled = onSelected != null;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      child: GestureDetector(
        onTap: enabled ? () => onSelected!(!selected) : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? selectedColor : OB.white,
            border: Border.all(color: OB.black, width: OB.outline),
            borderRadius: BorderRadius.circular(OB.radiusPill),
            boxShadow: const [OB.buttonShadow],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected && showSelectedIcon) ...[
                const Icon(Icons.check_rounded, size: 18, color: OB.black),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: enabled ? OB.black : OB.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
