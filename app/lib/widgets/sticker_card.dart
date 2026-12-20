import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class StickerCard extends StatelessWidget {
  const StickerCard({
    required this.child,
    this.backgroundColor = OB.white,
    this.tiltDegrees = 0,
    this.padding = const EdgeInsets.all(16),
    super.key,
  }) : assert(tiltDegrees >= -1.5 && tiltDegrees <= 1.5),
       assert(
         backgroundColor == OB.white ||
             backgroundColor == OB.sunshine ||
             backgroundColor == OB.lagoon ||
             backgroundColor == OB.sunshineTint ||
             backgroundColor == OB.lagoonTint ||
             backgroundColor == OB.coralTint ||
             backgroundColor == OB.seaTint,
       );

  final Widget child;
  final Color backgroundColor;
  final double tiltDegrees;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tiltDegrees * math.pi / 180,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: OB.black, width: OB.outline),
          borderRadius: BorderRadius.circular(OB.radiusCard),
          boxShadow: const [OB.cardShadow],
        ),
        child: child,
      ),
    );
  }
}
