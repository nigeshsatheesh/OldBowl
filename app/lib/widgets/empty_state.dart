import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'bowly_button.dart';
import 'sticker_card.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.illustration,
    required this.headline,
    required this.actionLabel,
    required this.onAction,
    this.showCard = true,
    super.key,
  });

  final Widget illustration;
  final String headline;
  final String actionLabel;
  final VoidCallback onAction;
  final bool showCard;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: illustration),
        const SizedBox(height: 20),
        Text(
          headline,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: OB.black),
        ),
        const SizedBox(height: 20),
        BowlyButton(label: actionLabel, onPressed: onAction),
      ],
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: showCard ? StickerCard(child: content) : content,
      ),
    );
  }
}
