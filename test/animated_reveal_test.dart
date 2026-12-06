import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/slot1_public_access/views/widgets/auth_page.dart';

/// A banner whose text is its key, as the Slot 1 forms use it.
Widget banner(String text) => Text(text, key: ValueKey<String>(text));

Future<void> show(WidgetTester tester, Widget child) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

void main() {
  const String message =
      'Unable to connect. Check your connection and try again.';

  testWidgets(
    'the same banner can come back while its last copy is still fading',
    (tester) async {
      // Log in fails, the banner shows; Log in again clears it and the
      // same message returns before the fade-out has finished.
      await show(tester, AnimatedReveal(child: banner(message)));
      await tester.pumpAndSettle();
      await show(tester, const AnimatedReveal(child: null));
      await tester.pump(const Duration(milliseconds: 50));
      await show(tester, AnimatedReveal(child: banner(message)));
      await tester.pump(const Duration(milliseconds: 50));
      await show(tester, const AnimatedReveal(child: null));
      await tester.pump(const Duration(milliseconds: 50));
      await show(tester, AnimatedReveal(child: banner(message)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(message), findsOneWidget);
    },
  );

  testWidgets('an unchanged banner stays in place without fading again', (
    tester,
  ) async {
    await show(tester, AnimatedReveal(child: banner(message)));
    await tester.pumpAndSettle();
    await show(tester, AnimatedReveal(child: banner(message)));
    await tester.pump();
    // Still one copy, not a cross-fade between two.
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('tabs tapped quickly back and forth cross-fade without errors', (
    tester,
  ) async {
    for (final String tab in ['A', 'B', 'A', 'B', 'A']) {
      await show(tester, FadeSwitcher(child: banner(tab)));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsNothing);
  });
}
