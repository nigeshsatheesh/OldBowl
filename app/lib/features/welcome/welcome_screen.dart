import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../state/locale_provider.dart';
import '../../theme/tokens.dart';
import '../../widgets/bowly_button.dart';
import '../../widgets/pop_chip.dart';
import '../../widgets/sticker_card.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final isHindi = locale.languageCode == 'hi';

    return Scaffold(
      backgroundColor: OB.sunshine,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final heroHeight = (constraints.maxHeight * 0.19).clamp(
              96.0,
              172.0,
            );
            final languageGap = (constraints.maxHeight * 0.11).clamp(
              48.0,
              100.0,
            );

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    children: [
                      Center(
                        child: SizedBox(
                          width: 152,
                          child: StickerCard(
                            backgroundColor: OB.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const ExcludeSemantics(
                                  child: Icon(
                                    Icons.soup_kitchen_rounded,
                                    size: 40,
                                    color: OB.black,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  strings.welcomeLogo,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.baloo2(
                                    color: OB.black,
                                    fontSize: 26,
                                    height: 1.0,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        strings.welcomeTagline,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: OB.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Replace this reserved slot with the Bowly hero asset.
                      SizedBox(
                        key: const ValueKey('welcome-hero-placeholder'),
                        height: heroHeight,
                        child: const ExcludeSemantics(child: SizedBox.expand()),
                      ),
                      _introCard(
                        context,
                        backgroundColor: OB.lagoonTint,
                        icon: Icons.mic_none_rounded,
                        label: strings.welcomeRecordCard,
                        tiltDegrees: 1.2,
                      ),
                      const SizedBox(height: 12),
                      _introCard(
                        context,
                        backgroundColor: OB.coralTint,
                        icon: Icons.menu_book_rounded,
                        label: strings.welcomeCookCard,
                        tiltDegrees: -1.2,
                      ),
                      SizedBox(height: languageGap),
                      Row(
                        children: [
                          Expanded(
                            child: PopChip(
                              key: const ValueKey('welcome-language-en'),
                              label: strings.welcomeEnglishChoice,
                              selected: !isHindi,
                              onSelected: (_) => ref
                                  .read(localeProvider.notifier)
                                  .setLanguage('en'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: PopChip(
                              key: const ValueKey('welcome-language-hi'),
                              label: strings.welcomeHindiChoice,
                              selected: isHindi,
                              onSelected: (_) => ref
                                  .read(localeProvider.notifier)
                                  .setLanguage('hi'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: BowlyButton(
                          label: strings.welcomeNext,
                          variant: BowlyButtonVariant.accent,
                          onPressed: () => context.go('/home'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _introCard(
    BuildContext context, {
    required Color backgroundColor,
    required IconData icon,
    required String label,
    required double tiltDegrees,
  }) {
    return StickerCard(
      backgroundColor: backgroundColor,
      tiltDegrees: tiltDegrees,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: OB.white,
              border: Border.all(color: OB.black, width: OB.outlineSmall),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ExcludeSemantics(
              child: Icon(icon, size: 26, color: OB.black),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: OB.black, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
