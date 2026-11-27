import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_incidents_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/suggestion_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/undo_banner.dart';

import 'slot6_test_helpers.dart';

final Finder banner = find.byType(UndoBanner);
final Finder undo = find.descendant(of: banner, matching: find.text('Undo'));

/// Dashboard → Related → Compare 0098 → Dismiss with a reason → back on 6.1.
Future<RelatedLinksSession> dismiss0098(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final RelatedLinksSession session = await openCompare(
    tester,
    size: size,
    textScale: textScale,
  );
  await dismissWithReason(tester, 'Different person');
  expect(relatedScreen, findsOneWidget);
  return session;
}

void main() {
  testWidgets('After a dismissal, 6.1 matches Figma 6.5 with a banner', (
    tester,
  ) async {
    await dismiss0098(tester);
    expect(find.text('2 possible links left'), findsOneWidget);
    expect(find.widgetWithText(SuggestionCard, 'ITP-2026-0098'), findsNothing);
    expect(find.byType(SuggestionCard), findsNWidgets(2));

    expect(banner, findsOneWidget);
    expect(find.text('Suggestion dismissed'), findsOneWidget);
    expect(find.text('Demo only. The reason was not saved.'), findsOneWidget);
    expect(find.text('Reason saved to the audit trail.'), findsNothing);
    expect(undo, findsOneWidget);
  });

  testWidgets('Undo restores the suggestion at once and hides the banner', (
    tester,
  ) async {
    final RelatedLinksSession session = await dismiss0098(tester);
    await tester.tap(undo);
    await tester.pump();

    expect(banner, findsNothing);
    expect(find.text('3 possible links found'), findsOneWidget);
    expect(find.byType(SuggestionCard), findsNWidgets(3));
    expect(session.isDismissed('ITP-2026-0098'), isFalse);
    expect(session.reasonFor('ITP-2026-0098'), isNull);

    // Nothing else is pending.
    await tester.pump(RelatedIncidentsController.bannerDuration * 2);
    expect(find.byType(SuggestionCard), findsNWidgets(3));
  });

  testWidgets('The banner disappears after 5 seconds; the dismissal stays', (
    tester,
  ) async {
    final RelatedLinksSession session = await dismiss0098(tester);
    expect(
      RelatedIncidentsController.bannerDuration,
      const Duration(seconds: 5),
    );

    // The timer starts as 6.2 begins to close, so its closing animation
    // (under half a second) is already part of the 5 seconds.
    await tester.pump(const Duration(seconds: 4));
    expect(banner, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(banner, findsNothing);

    expect(session.isDismissed('ITP-2026-0098'), isTrue);
    expect(find.text('2 possible links left'), findsOneWidget);
  });

  testWidgets('Leaving 6.1 hides the banner; the dismissal stays', (
    tester,
  ) async {
    final RelatedLinksSession session = await dismiss0098(tester);
    expect(banner, findsOneWidget);

    await doubleTap(tester, inNav('Home'));
    expectOnlyDashboard();
    await doubleTap(tester, inNav('Related'));
    expect(banner, findsNothing);
    expect(find.text('2 possible links left'), findsOneWidget);
    expect(session.isDismissed('ITP-2026-0098'), isTrue);

    // The old timer was cancelled: nothing changes later.
    await tester.pump(RelatedIncidentsController.bannerDuration * 2);
    expect(banner, findsNothing);
  });

  testWidgets('The banner does not cover the page and is announced', (
    tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await dismiss0098(tester);

    // The page ends above the banner.
    final Rect page = tester.getRect(
      find.descendant(of: relatedScreen, matching: find.byType(Scrollable)),
    );
    expect(page.bottom, lessThanOrEqualTo(tester.getRect(banner).top));

    final Size undoSize = tester.getSize(
      find.ancestor(of: undo, matching: find.byType(InkWell)),
    );
    expect(undoSize.width, greaterThanOrEqualTo(44));
    expect(undoSize.height, greaterThanOrEqualTo(44));
    expect(
      tester.getSemantics(undo),
      isSemantics(label: 'Undo', isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Suggestion dismissed')),
      isSemantics(isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('At 390 the banner is fixed above the navigation', (
    tester,
  ) async {
    await loadInter(tester);
    await dismiss0098(tester);
    final Finder page = find.descendant(
      of: relatedScreen,
      matching: find.byType(SingleChildScrollView),
    );
    expect(find.descendant(of: page, matching: banner), findsNothing);
    await tester.pump(RelatedIncidentsController.bannerDuration);
  });

  testWidgets('With very large text the banner moves into the page', (
    tester,
  ) async {
    await loadInter(tester);
    await dismiss0098(tester, size: const Size(320, 568), textScale: 3);
    final Finder page = find.descendant(
      of: relatedScreen,
      matching: find.byType(SingleChildScrollView),
    );
    expect(find.descendant(of: page, matching: banner), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The page had been scrolled down to 0098's Compare. It scrolls back
    // by itself, so the banner and Undo are on screen without any help.
    final Rect visible = tester.getRect(page);
    final Rect shown = tester.getRect(banner);
    expect(shown.top, greaterThanOrEqualTo(visible.top));
    expect(tester.getRect(undo).bottom, lessThanOrEqualTo(visible.bottom));

    // Undo works there.
    await tester.tap(undo);
    await tester.pump();
    expect(banner, findsNothing);
    expect(find.text('3 possible links found'), findsOneWidget);
  });

  const Map<String, (Size, double)> layouts = {
    '320x568 at 2x': (Size(320, 568), 2),
    '320x568 at 3x': (Size(320, 568), 3),
    'landscape': (Size(844, 390), 1),
  };

  layouts.forEach((name, layout) {
    testWidgets('No overflow or broken words with the banner: $name', (
      tester,
    ) async {
      await loadInter(tester);
      await dismiss0098(tester, size: layout.$1, textScale: layout.$2);
      expect(banner, findsOneWidget);
      expect(tester.takeException(), isNull);
      expectNoBrokenWords(tester, banner);
      // Let the banner's timer finish.
      await tester.pump(RelatedIncidentsController.bannerDuration);
    });
  });
}
