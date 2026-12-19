import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class BowlyProgress extends StatelessWidget {
  const BowlyProgress({
    required this.progressPercent,
    this.height = 24,
    super.key,
  }) : assert(progressPercent >= 0 && progressPercent <= 100),
       assert(height >= 6);

  final double progressPercent;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: OB.white,
        border: Border.all(color: OB.black, width: OB.outline),
        borderRadius: BorderRadius.circular(OB.radiusPill),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: constraints.maxWidth * (progressPercent / 100),
              height: double.infinity,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: OB.sunshine,
                  borderRadius: BorderRadius.all(
                    Radius.circular(OB.radiusPill),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
