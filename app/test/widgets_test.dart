import 'package:app/l10n/generated/app_localizations.dart';
import 'package:app/theme/tokens.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:app/widgets/bowly_input.dart';
import 'package:app/widgets/bowly_toast.dart';
import 'package:app/widgets/stage_progress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('BowlyButton meets touch size and presses into its shadow', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: obTheme(const Locale('en')),
          home: Scaffold(
            body: Center(
              child: BowlyButton(
                label: 'Next',
                onPressed: () => pressed = true,
              ),
            ),
          ),
        ),
      ),
    );

    final button = find.byType(BowlyButton);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    var animatedButton = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect((animatedButton.decoration! as BoxDecoration).boxShadow, isNotEmpty);

    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 120));

    animatedButton = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect((animatedButton.decoration! as BoxDecoration).boxShadow, isEmpty);
    expect(
      animatedButton.transform!.getTranslation().x,
      OB.pressedTranslation.dx,
    );

    await gesture.up();
    await tester.pump();
    expect(pressed, isTrue);
  });

  testWidgets('Hindi stage status, feedback, and input error render', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: obTheme(const Locale('hi')),
        home: Scaffold(
          body: ListView(
            children: const [
              StageProgress.dots(completed: 1, total: 3),
              BowlyToast(
                variant: BowlyFeedbackVariant.error,
                message: 'फिर कोशिश करें।',
              ),
              BowlyInput(errorText: 'यह जानकारी ज़रूरी है।'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('3 में से 2 पूरे'), findsOneWidget);
    expect(find.text('कुछ गड़बड़ हुई'), findsOneWidget);
    expect(find.text('यह जानकारी ज़रूरी है।'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.warning_rounded), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
