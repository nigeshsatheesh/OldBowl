import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import 'bowly_progress.dart';

enum StageProgressVariant { bar, dots }

class StageProgress extends StatelessWidget {
  const StageProgress.bar({
    required this.stageLabel,
    required this.progressPercent,
    super.key,
  }) : variant = StageProgressVariant.bar,
       completed = 0,
       total = 0;

  const StageProgress.dots({
    required this.completed,
    required this.total,
    super.key,
  }) : variant = StageProgressVariant.dots,
       stageLabel = '',
       progressPercent = 0,
       assert(completed >= 0 && total >= completed);

  final StageProgressVariant variant;
  final String stageLabel;
  final double progressPercent;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return switch (variant) {
      StageProgressVariant.bar => _buildBar(context),
      StageProgressVariant.dots => _buildDots(context),
    };
  }

  Widget _buildBar(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) {
            final offset = Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(position: offset, child: child),
            );
          },
          child: Padding(
            key: ValueKey(stageLabel),
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              stageLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: OB.black),
            ),
          ),
        ),
        BowlyProgress(progressPercent: progressPercent.clamp(0.0, 100.0)),
      ],
    );
  }

  Widget _buildDots(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final sorted = completed < total ? completed + 1 : total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.sortedProgress(sorted, total),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: OB.black),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List<Widget>.generate(total, (index) {
            final isComplete = index < completed;
            final isCurrent = index == completed && completed < total;
            final statusLabel = isComplete
                ? strings.stageProgressCompleted(index + 1)
                : isCurrent
                ? strings.stageProgressCurrent(index + 1)
                : strings.stageProgressPending(index + 1);

            return Semantics(
              label: statusLabel,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isComplete
                      ? OB.lagoon
                      : isCurrent
                      ? OB.sunshine
                      : OB.white,
                  border: Border.all(color: OB.black, width: OB.outlineSmall),
                  borderRadius: BorderRadius.circular(OB.radiusPill),
                ),
                child: Center(
                  child: isComplete
                      ? const Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: OB.black,
                        )
                      : Text(
                          '${index + 1}',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: OB.black,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
