import 'package:app/features/gallery/gallery_screen.dart';
import 'package:app/widgets/lang_toggle.dart';
import 'package:app/main.dart';
import 'package:app/widgets/bowly_button.dart';
import 'package:app/widgets/bowly_dialog.dart';
import 'package:app/widgets/bowly_toast.dart';
import 'package:app/widgets/chat_bubble.dart';
import 'package:app/widgets/uncertainty_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('gallery is reachable, bilingual, and contains the widgets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    await tester.ensureVisible(find.text('Next →'));
    await tester.tap(find.text('Next →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open widget gallery'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final gallery = find.byType(GalleryScreen);
    expect(gallery, findsOneWidget);
    expect(
      find.descendant(of: gallery, matching: find.byType(LangToggle)),
      findsOneWidget,
    );
    expect(tester.widget<Slider>(find.byType(Slider)).max, 1.3);

    await tester.tap(
      find.descendant(
        of: gallery,
        matching: find.byKey(const ValueKey('language-hi')),
      ),
    );
    await tester.pump();
    expect(find.text('विजेट गैलरी'), findsOneWidget);

    await tester.drag(find.byType(Slider), const Offset(1000, 0));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Slider>(find.byType(Slider)).value,
      closeTo(1.3, 0.01),
    );

    for (final section in [
      'बाउली बटन',
      'स्टिकर कार्ड और रेसिपी कार्ड',
      'पॉप चिप',
      'बाउली इनपुट',
      'बाउली प्रगति',
      'बाउली संदेश और संवाद',
    ]) {
      await tester.scrollUntilVisible(
        find.text(section),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final exception = tester.takeException();
      if (exception != null) {
        fail('Layout exception in $section: $exception');
      }
    }
    expect(find.byType(BowlyToast), findsNWidgets(4));
    await tester.scrollUntilVisible(
      find.widgetWithText(BowlyButton, 'सफल'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final successButton = find.widgetWithText(BowlyButton, 'सफल');
    await tester.ensureVisible(successButton);
    await tester.pump();
    await tester.tap(successButton);
    await tester.pump();
    expect(find.byType(BowlyDialog), findsOneWidget);
    await tester.tap(find.byTooltip('बंद करें'));
    await tester.pump();

    for (final section in [
      'बाउली नेविगेशन बार',
      'मात्रा और स्वाद बैज',
      'अनुमानित मात्रा बैज',
      'लोगों की संख्या',
      'सामग्री सूची',
      'पकाने के संकेत',
      'रेसिपी की स्थितियाँ',
      'खाली सूची',
      'अनिश्चितता कार्ड',
      'बातचीत के संदेश',
    ]) {
      await tester.scrollUntilVisible(
        find.text(section),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final exception = tester.takeException();
      if (exception != null) {
        fail('Layout exception in $section: $exception');
      }
    }
    expect(find.byType(UncertaintyCard), findsNWidgets(2));
    expect(find.byType(ChatBubble), findsNWidgets(2));

    expect(tester.takeException(), isNull);
  });
}
