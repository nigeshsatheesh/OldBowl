import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

enum BowlyNavItem { myBowl, settings }

class BowlyNavBar extends StatelessWidget {
  const BowlyNavBar({
    required this.onMyBowl,
    required this.onAdd,
    required this.onSettings,
    this.activeItem,
    super.key,
  });

  final VoidCallback onMyBowl;
  final VoidCallback onAdd;
  final VoidCallback onSettings;
  final BowlyNavItem? activeItem;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: OB.sand,
        border: Border.all(color: OB.black, width: OB.outline),
        borderRadius: BorderRadius.circular(OB.radiusCard),
        boxShadow: const [OB.cardShadow],
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
              icon: Icons.menu_book_rounded,
              label: strings.navMyBowl,
              onTap: onMyBowl,
              selected: activeItem == BowlyNavItem.myBowl,
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: strings.navAdd,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: strings.navAdd,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onAdd,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: OB.sunshine,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: OB.black,
                              width: OB.outline,
                            ),
                            boxShadow: const [OB.buttonShadow],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 32,
                            color: OB.black,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    strings.navAdd,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: OB.black),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _NavItem(
              icon: Icons.settings_rounded,
              label: strings.navSettings,
              onTap: onSettings,
              selected: activeItem == BowlyNavItem.settings,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.selected,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(OB.radiusPill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            decoration: BoxDecoration(
              color: selected ? OB.lagoonTint : Colors.transparent,
              borderRadius: BorderRadius.circular(OB.radiusPill),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: OB.black),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: OB.black,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
