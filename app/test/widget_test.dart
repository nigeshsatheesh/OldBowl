import 'package:app/l10n/generated/app_localizations.dart';
import 'package:app/main.dart';
import 'package:app/theme/tokens.dart';
import 'package:app/widgets/pop_chip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('launches on S01, switches languages, and advances to S02', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    expect(find.text('OLD\nBOWL'), findsOneWidget);
    expect(
      find.text('Preserving Traditions, One Recipe at a Time'),
      findsOneWidget,
    );
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
      OB.sand,
    );
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
      OB.sunshine,
    );
    expect(
      tester
          .widget<PopChip>(find.byKey(const ValueKey('welcome-language-en')))
          .selected,
      isTrue,
    );
    expect(tester.getRect(find.text('Next →')).bottom, lessThanOrEqualTo(852));

    final hindiChoice = find.byKey(const ValueKey('welcome-language-hi'));
    await tester.ensureVisible(hindiChoice);
    await tester.tap(hindiChoice);
    await tester.pumpAndSettle();
    expect(find.text('हर रेसिपी के साथ परंपराएँ सँजोएँ'), findsOneWidget);
    expect(
      find.text('दादी के साथ खाना बनाते हुए रिकॉर्ड करें'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<PopChip>(find.byKey(const ValueKey('welcome-language-hi')))
          .selected,
      isTrue,
    );

    final englishChoice = find.byKey(const ValueKey('welcome-language-en'));
    await tester.ensureVisible(englishChoice);
    await tester.tap(englishChoice);
    await tester.pumpAndSettle();
    expect(
      find.text('Preserving Traditions, One Recipe at a Time'),
      findsOneWidget,
    );

    final nextButton = find.text('Next →');
    await tester.ensureVisible(nextButton);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    expect(find.text('Namaste!'), findsOneWidget);
    expect(find.text("What's cooking today?"), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
      OB.sand,
    );
  });

  test('localizations expose both supported locales', () {
    expect(
      AppLocalizations.supportedLocales,
      containsAll(const [Locale('en'), Locale('hi')]),
    );
  });
}
