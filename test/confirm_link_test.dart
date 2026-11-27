import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/compare_reports_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_scope.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/case_link.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/sample_report_comparisons.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/case_details_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/compare_reports_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/confirm_link_sheet.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/suggestion_card.dart';

import 'slot6_test_helpers.dart';

final Finder sheet = find.byType(ConfirmLinkSheet);
final Finder caseScreen = find.byType(CaseDetailsView);

void main() {
  group('Confirm Link sheet (6.3)', () {
    testWidgets('Confirm link opens the sheet once, with Figma text', (
      tester,
    ) async {
      await openCompare(tester);
      await doubleTap(tester, confirmLinkButton);
      expect(sheet, findsOneWidget);

      final Text title = tester.widget(find.text('Link these reports?'));
      expect(title.style!.fontSize, 18);
      expect(title.style!.fontWeight, FontWeight.w700);
      for (final text in [
        'ITP-2026-0131 matches ITP-2026-0098.',
        'Existing case found',
        'ITP-2026-0098 is already in CASE-021.',
        'This report will be added to that case.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.widgetWithText(ActionButton, 'Cancel'), findsOneWidget);
      expect(confirmCaseButton, findsOneWidget);

      // The designer's note for a missing case is not shown.
      expect(find.text('IF THERE WERE NO EXISTING CASE'), findsNothing);
      expect(
        find.text('A new case is created and both reports grouped.'),
        findsNothing,
      );
    });

    testWidgets('It never claims anyone will be notified', (tester) async {
      await openCompare(tester);
      await doubleTap(tester, confirmLinkButton);
      expect(
        find.text('J. Reyes and L. Cruz would be notified.'),
        findsOneWidget,
      );
      expect(find.text('J. Reyes and L. Cruz will be notified.'), findsNothing);
      expect(
        find.widgetWithText(
          DemoNote,
          'Demo only. No one is notified and nothing is saved.',
        ),
        findsOneWidget,
      );
    });

    final Map<String, Future<void> Function(WidgetTester)> closes = {
      'Cancel': (tester) async {
        final Finder cancel = find.widgetWithText(ActionButton, 'Cancel');
        await tester.ensureVisible(cancel);
        await tester.pumpAndSettle();
        await tester.tap(cancel);
        await tester.pumpAndSettle();
      },
      'Back': back,
      'A tap outside': (tester) async {
        await tester.tapAt(const Offset(195, 20));
        await tester.pumpAndSettle();
      },
    };

    closes.forEach((name, close) {
      testWidgets('$name links nothing and stays on 6.2', (tester) async {
        final RelatedLinksSession session = await openCompare(tester);
        int notified = 0;
        session.addListener(() => notified++);
        await doubleTap(tester, confirmLinkButton);

        await close(tester);
        expect(sheet, findsNothing);
        expect(compareScreen, findsOneWidget);
        expect(caseScreen, findsNothing);
        expect(session.isLinked('ITP-2026-0098'), isFalse);
        expect(notified, 0);

        // 6.1 is unchanged.
        await back(tester);
        expect(find.byType(SuggestionCard), findsNWidgets(3));
        expect(find.text('3 possible links found'), findsOneWidget);
      });
    });
  });

  group('Confirming', () {
    testWidgets('Links once and opens 6.6 with only the dashboard below', (
      tester,
    ) async {
      final RelatedLinksSession session = await openCompare(tester);
      int notified = 0;
      session.addListener(() => notified++);
      final DateTime before = DateTime.now();
      await confirmLinkVia(tester);
      final DateTime after = DateTime.now();

      expect(caseScreen, findsOneWidget);
      expect(
        find.byType(PersonnelDashboardView, skipOffstage: false),
        findsOneWidget,
      );
      for (final Type page in [CompareReportsView, RelatedIncidentsView]) {
        expect(find.byType(page, skipOffstage: false), findsNothing);
      }

      expect(notified, 1);
      final CaseLink link = session.linkFor('ITP-2026-0098')!;
      expect(link.caseNumber, 'CASE-021');
      expect(link.addedReference, 'ITP-2026-0131');
      expect(link.confirmedBy, 'J. Reyes');
      // The real time of the confirmation, not Figma's 10:42.
      expect(link.confirmedAt.isBefore(before), isFalse);
      expect(link.confirmedAt.isAfter(after), isFalse);

      // Back returns to the dashboard.
      await back(tester);
      expectOnlyDashboard();
      expect(caseScreen, findsNothing);
    });

    testWidgets('A double tap on confirm links once', (tester) async {
      final RelatedLinksSession session = await openCompare(tester);
      int notified = 0;
      session.addListener(() => notified++);
      await doubleTap(tester, confirmLinkButton);
      await doubleTap(tester, confirmCaseButton);

      expect(notified, 1);
      expect(find.byType(CaseDetailsView, skipOffstage: false), findsOne);
    });

    testWidgets('Afterwards 6.1 has two suggestions and no banner', (
      tester,
    ) async {
      final RelatedLinksSession session = await openCompare(tester);
      await confirmLinkVia(tester);
      await doubleTap(tester, inNav('Related'));

      expect(find.text('2 possible links left'), findsOneWidget);
      expect(
        find.widgetWithText(SuggestionCard, 'ITP-2026-0098'),
        findsNothing,
      );
      expect(find.byType(SuggestionCard), findsNWidgets(2));
      expect(find.text('Suggestion dismissed'), findsNothing);

      // Dismissing the others still works and does not undo the link.
      session.dismiss('ITP-2026-0044', reason: 'Different scam');
      await tester.pumpAndSettle();
      expect(find.text('1 possible link left'), findsOneWidget);
      session.restore('ITP-2026-0044');
      await tester.pumpAndSettle();
      expect(find.text('2 possible links left'), findsOneWidget);
      expect(session.isLinked('ITP-2026-0098'), isTrue);
    });

    testWidgets('After Dismiss and Undo, 0098 can still be linked', (
      tester,
    ) async {
      final RelatedLinksSession session = await openCompare(tester);
      await dismissWithReason(tester, 'Different person');
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('3 possible links found'), findsOneWidget);

      await doubleTap(tester, compareIn('ITP-2026-0098'));
      await confirmLinkVia(tester);
      expect(caseScreen, findsOneWidget);
      expect(session.isLinked('ITP-2026-0098'), isTrue);
      expect(session.isDismissed('ITP-2026-0098'), isFalse);
    });
  });

  group('Controller', () {
    Future<(CompareReportsController, RelatedLinksSession)> setUpController(
      WidgetTester tester,
    ) async {
      final RelatedLinksSession session = RelatedLinksSession();
      addTearDown(session.dispose);
      final GlobalKey<NavigatorState> key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          theme: AppTheme.light,
          onGenerateRoute: AppRouter.onGenerateRoute,
          builder: (context, child) =>
              RelatedLinksScope(session: session, child: child!),
          initialRoute: AppRoutes.personnelDashboard,
        ),
      );
      await tester.pumpAndSettle();
      final CompareReportsController controller = CompareReportsController(
        key.currentState!,
        session,
        sampleReportComparisons['ITP-2026-0098']!,
        clock: () => DateTime(2026, 11, 27, 10, 42),
      );
      addTearDown(controller.dispose);
      return (controller, session);
    }

    testWidgets('Uses the injected clock for the confirmation time', (
      tester,
    ) async {
      final (controller, session) = await setUpController(tester);
      expect(controller.canConfirmLink, isTrue);
      await controller.confirmLink(confirm: () async => true);
      await tester.pumpAndSettle();

      expect(
        session.linkFor('ITP-2026-0098')!.confirmedAt,
        DateTime(2026, 11, 27, 10, 42),
      );
      expect(controller.canConfirmLink, isFalse);

      // A second confirmation changes nothing.
      int notified = 0;
      session.addListener(() => notified++);
      await controller.confirmLink(confirm: () async => true);
      expect(notified, 0);
    });

    testWidgets('A cancelled confirmation changes nothing', (tester) async {
      final (controller, session) = await setUpController(tester);
      await controller.confirmLink(confirm: () async => false);
      expect(session.isLinked('ITP-2026-0098'), isFalse);
      expect(controller.canConfirmLink, isTrue);
    });
  });

  group('Layout', () {
    const Map<String, (Size, double)> layouts = {
      '320x568 at 2x': (Size(320, 568), 2),
      '320x568 at 3x': (Size(320, 568), 3),
      '390x844 at 3x': (Size(390, 844), 3),
      'landscape': (Size(844, 390), 1),
    };

    layouts.forEach((name, layout) {
      testWidgets('The sheet has no overflow or broken words: $name', (
        tester,
      ) async {
        await loadInter(tester);
        await openCompare(tester, size: layout.$1, textScale: layout.$2);
        await tester.ensureVisible(confirmLinkButton);
        await tester.pumpAndSettle();
        await tester.tap(confirmLinkButton);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, sheet);
        for (final button in [
          confirmCaseButton,
          find.widgetWithText(ActionButton, 'Cancel'),
        ]) {
          expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
        }
      });
    });
  });
}
