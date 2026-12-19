import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';

class ServingsStepper extends StatefulWidget {
  const ServingsStepper({
    required this.servings,
    required this.onChanged,
    super.key,
  }) : assert(servings >= 1);

  final int servings;
  final ValueChanged<int> onChanged;

  @override
  State<ServingsStepper> createState() => _ServingsStepperState();
}

class _ServingsStepperState extends State<ServingsStepper> {
  bool _increasing = true;

  @override
  void didUpdateWidget(covariant ServingsStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    _increasing = widget.servings >= oldWidget.servings;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ServingButton(
          icon: Icons.remove_rounded,
          label: strings.decreaseServings,
          onPressed: widget.servings > 1
              ? () => widget.onChanged(widget.servings - 1)
              : null,
        ),
        const SizedBox(width: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) {
            final offset = Tween<Offset>(
              begin: Offset(0, _increasing ? 1 : -1),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation);
            return ClipRect(
              child: SlideTransition(
                position: offset,
                child: FadeTransition(opacity: animation, child: child),
              ),
            );
          },
          child: Text(
            '${widget.servings}',
            key: ValueKey(widget.servings),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: OB.black, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 16),
        _ServingButton(
          icon: Icons.add_rounded,
          label: strings.increaseServings,
          onPressed: () => widget.onChanged(widget.servings + 1),
        ),
      ],
    );
  }
}

class _ServingButton extends StatelessWidget {
  const _ServingButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: enabled ? OB.sunshine : OB.white,
                shape: BoxShape.circle,
                border: Border.all(color: OB.black, width: OB.outline),
                boxShadow: enabled ? const [OB.buttonShadow] : const [],
              ),
              child: Icon(icon, color: OB.black),
            ),
          ),
        ),
      ),
    );
  }
}
