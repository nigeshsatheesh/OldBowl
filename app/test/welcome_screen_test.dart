import 'package:app/features/welcome/welcome_screen.dart';
import 'package:app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('fits a small Hindi screen at 1.3x without layout errors', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    expect(
      MediaQuery.of(tester.element(find.byType(WelcomeScreen))).textScaler
          .scale(16),
      closeTo(20.8, 0.01),
    );
    final hindiChoice = find.byKey(const ValueKey('welcome-language-hi'));
    await tester.ensureVisible(hindiChoice);
    await tester.tap(hindiChoice);
    await tester.pumpAndSettle();

    expect(find.text('हर रेसिपी के साथ परंपराएँ सँजोएँ'), findsOneWidget);
    expect(find.text('हम लिखेंगे, आप पकाइए'), findsOneWidget);
    await tester.ensureVisible(find.text('आगे →'));
    expect(find.text('आगे →'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
