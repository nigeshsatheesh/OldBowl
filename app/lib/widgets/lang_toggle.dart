import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

class LangToggle extends StatelessWidget {
  const LangToggle({required this.locale, required this.onChanged, super.key});

  final Locale locale;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isHindi = locale.languageCode == 'hi';

    return Semantics(
      label: strings.languageToggleLabel,
      child: Container(
        decoration: BoxDecoration(
          color: OB.white,
          border: Border.all(color: OB.black, width: OB.outline),
          borderRadius: BorderRadius.circular(OB.radiusPill),
          boxShadow: const [OB.buttonShadow],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LangOption(
              key: const ValueKey('language-en'),
              code: 'en',
              text: 'EN',
              label: strings.englishLanguage,
              selected: !isHindi,
              onChanged: onChanged,
            ),
            _LangOption(
              key: const ValueKey('language-hi'),
              code: 'hi',
              text: 'हि',
              label: strings.hindiLanguage,
              selected: isHindi,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _LangOption extends StatelessWidget {
  const _LangOption({
    required this.code,
    required this.text,
    required this.label,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final String code;
  final String text;
  final String label;
  final bool selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(code),
          borderRadius: BorderRadius.circular(OB.radiusPill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? OB.lagoon : Colors.transparent,
                borderRadius: BorderRadius.circular(OB.radiusPill),
              ),
              child: Center(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: OB.black, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
