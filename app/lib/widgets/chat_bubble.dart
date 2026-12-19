import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

enum ChatBubbleRole { user, assistant }

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    required this.role,
    required this.text,
    this.avatar,
    super.key,
  });

  final ChatBubbleRole role;
  final String text;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    final isAssistant = role == ChatBubbleRole.assistant;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 400.0;
        final maxBubbleWidth =
            (availableWidth * 0.82 - (isAssistant ? 48.0 : 0.0)).clamp(
              0.0,
              availableWidth,
            );

        return Align(
          alignment: isAssistant
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAssistant) ...[
                _MascotAvatar(avatar: avatar),
                const SizedBox(width: 8),
              ],
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isAssistant ? OB.lagoonTint : OB.sunshineTint,
                    border: Border.all(color: OB.black, width: OB.outline),
                    borderRadius: BorderRadius.circular(OB.radiusCard),
                    boxShadow: const [OB.cardShadow],
                  ),
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: OB.black),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MascotAvatar extends StatelessWidget {
  const _MascotAvatar({required this.avatar});

  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: OB.white,
        shape: BoxShape.circle,
        border: Border.all(color: OB.black, width: OB.outlineSmall),
      ),
      alignment: Alignment.center,
      child: ExcludeSemantics(
        child: avatar ?? const Text('🥣', style: TextStyle(fontSize: 22)),
      ),
    );
  }
}
