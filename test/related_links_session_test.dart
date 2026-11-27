import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/itrace_app.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_incidents_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_scope.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/case_link.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/match_confidence.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';

/// A real navigator for controllers that need one.
Future<NavigatorState> navigator(WidgetTester tester) async {
  final GlobalKey<NavigatorState> key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(navigatorKey: key, home: const SizedBox()),
  );
  return key.currentState!;
}

void main() {
  group('RelatedLinksSession', () {
    test('Dismiss and restore notify only when something changes', () {
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);
      int notified = 0;
      session.addListener(() => notified++);

      session.dismiss('ITP-2026-0098');
      session.dismiss('ITP-2026-0098');
      expect(session.isDismissed('ITP-2026-0098'), isTrue);
      expect(notified, 1);

      session.restore('ITP-2026-0098');
      session.restore('ITP-2026-0098');
      expect(session.isDismissed('ITP-2026-0098'), isFalse);
      expect(notified, 2);
    });

    test('A dismissal keeps its reason until it is restored', () {
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);

      session.dismiss('ITP-2026-0098', reason: 'Different person');
      expect(session.reasonFor('ITP-2026-0098'), 'Different person');
      expect(session.reasonFor('ITP-2026-0071'), isNull);

      session.restore('ITP-2026-0098');
      expect(session.isDismissed('ITP-2026-0098'), isFalse);
      expect(session.reasonFor('ITP-2026-0098'), isNull);
    });

    test('A link is kept once, with no Undo', () {
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);
      int notified = 0;
      session.addListener(() => notified++);
      final CaseLink link = CaseLink(
        caseNumber: 'CASE-021',
        addedReference: 'ITP-2026-0131',
        confirmedBy: 'J. Reyes',
        confirmedAt: DateTime(2026, 11, 27, 10, 42),
      );

      expect(session.link('ITP-2026-0098', link), isTrue);
      expect(session.link('ITP-2026-0098', link), isFalse);
      expect(notified, 1);
      expect(session.isLinked('ITP-2026-0098'), isTrue);
      expect(session.linkFor('ITP-2026-0098'), same(link));
      expect(session.linksInto('CASE-021'), [link]);
      expect(session.linksInto('CASE-999'), isEmpty);

      // Restore is for dismissals only: it does not undo a link.
      session.restore('ITP-2026-0098');
      expect(session.isLinked('ITP-2026-0098'), isTrue);
    });

    test('Each new session starts empty', () {
      final RelatedLinksSession first = RelatedLinksSession()
        ..dismiss('ITP-2026-0044');
      final RelatedLinksSession second = RelatedLinksSession();
      expect(second.isDismissed('ITP-2026-0044'), isFalse);
      first.dispose();
      second.dispose();
    });
  });

  group('RelatedIncidentsController', () {
    testWidgets('Uses the injected session', (tester) async {
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);
      final RelatedIncidentsController controller = RelatedIncidentsController(
        await navigator(tester),
        session,
      );
      addTearDown(controller.dispose);

      expect(controller.headline, '3 possible links found');
      expect(controller.check.reference, 'ITP-2026-0131');
      expect(
        [
          for (final suggestion in controller.visibleSuggestions)
            suggestion.confidence,
        ],
        [MatchConfidence.high, MatchConfidence.medium, MatchConfidence.low],
      );

      int notified = 0;
      controller.addListener(() => notified++);
      session.dismiss('ITP-2026-0071');
      expect(notified, 1);
      expect(controller.headline, '2 possible links left');
      expect(controller.visibleSuggestions.map((s) => s.reference), [
        'ITP-2026-0098',
        'ITP-2026-0044',
      ]);

      session.dismiss('ITP-2026-0098');
      expect(controller.headline, '1 possible link left');
      session.dismiss('ITP-2026-0044');
      expect(controller.headline, '0 possible links left');
      expect(controller.isEmpty, isTrue);
    });

    testWidgets('Stops listening when disposed, and leaves the session', (
      tester,
    ) async {
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);
      final RelatedIncidentsController controller = RelatedIncidentsController(
        await navigator(tester),
        session,
      )..dispose();

      // A disposed listener would throw here.
      session.dismiss('ITP-2026-0098');
      expect(session.isDismissed('ITP-2026-0098'), isTrue);
      expect(controller.isEmpty, isFalse);
    });
  });

  testWidgets('ITraceApp shares one session with every 6.1 it opens', (
    tester,
  ) async {
    await tester.pumpWidget(const ITraceApp());
    // Let the splash move on.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    final NavigatorState nav = tester.state(find.byType(Navigator).first);
    nav.pushNamed(AppRoutes.relatedIncidents);
    await tester.pumpAndSettle();
    expect(find.byType(RelatedIncidentsView), findsOneWidget);

    final RelatedLinksSession? session = tester
        .element(find.byType(RelatedIncidentsView))
        .getInheritedWidgetOfExactType<RelatedLinksScope>()
        ?.session;
    expect(session, isNotNull);

    session!.dismiss('ITP-2026-0098');
    await tester.pumpAndSettle();
    expect(find.text('2 possible links left'), findsOneWidget);

    // A new 6.1 uses the same app-owned session.
    nav.pop();
    await tester.pumpAndSettle();
    nav.pushNamed(AppRoutes.relatedIncidents);
    await tester.pumpAndSettle();
    expect(find.text('2 possible links left'), findsOneWidget);
    expect(
      tester
          .element(find.byType(RelatedIncidentsView))
          .getInheritedWidgetOfExactType<RelatedLinksScope>()
          ?.session,
      same(session),
    );
  });
}
