import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

enum BowlyButtonVariant { primary, secondary, accent, ghost }

class BowlyButton extends StatefulWidget {
  const BowlyButton({
    required this.label,
    required this.onPressed,
    this.variant = BowlyButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final BowlyButtonVariant variant;

  @override
  State<BowlyButton> createState() => _BowlyButtonState();
}

class _BowlyButtonState extends State<BowlyButton> {
  bool _pressed = false;

  Color get _backgroundColor => switch (widget.variant) {
    BowlyButtonVariant.primary => OB.sunshine,
    BowlyButtonVariant.secondary => OB.lagoon,
    BowlyButtonVariant.accent => OB.coral,
    BowlyButtonVariant.ghost => OB.white,
  };

  void _setPressed(bool pressed) {
    if (widget.onPressed != null && _pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final pressed = enabled && _pressed;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 120);

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          transform: Matrix4.translationValues(
            pressed ? OB.pressedTranslation.dx : 0,
            pressed ? OB.pressedTranslation.dy : 0,
            0,
          ),
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? _backgroundColor : OB.white,
            border: Border.all(color: OB.black, width: OB.outline),
            borderRadius: BorderRadius.circular(OB.radiusPill),
            boxShadow: pressed ? const [] : const [OB.buttonShadow],
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                color: enabled ? OB.black : OB.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
