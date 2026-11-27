import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/constants/app_colors.dart';
import 'package:itraceph/shared/widgets/demo_note.dart';
import 'package:itraceph/shared/widgets/info_pill.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/shared/widgets/route_placeholder.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/case_details_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/case_link.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/match_confidence.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/sample_incident_cases.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/case_details_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/activity_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/case_stat_tiles.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/case_updated_banner.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/confidence_pill.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/grouped_reports_card.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/widgets/tag_pill.dart';

import 'slot6_test_helpers.dart';

final Finder caseScreen = find.byType(CaseDetailsView);

Finder rowOf(String reference) => find.byWidgetPredicate(
  (widget) =>
      widget is GroupedReportRow && widget.report.reference == reference,
);

/// Dashboard → Related → Compare 0098 → Confirm link → Confirm.
Future<RelatedLinksSession> openCaseAfterLink(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final RelatedLinksSession session = await openCompare(
    tester,
    size: size,
    textScale: textScale,
  );
  await confirmLinkVia(tester);
  expect(caseScreen, findsOneWidget);
  return session;
}

void main() {
  group('Content after a link', () {
    testWidgets('The banner says the case changed, and no one was notified', (
      tester,
    ) async {
      await openCaseAfterLink(tester);
      expect(find.byType(CaseUpdatedBanner), findsOneWidget);
      expect(find.text('Case updated · ITP-2026-0131 linked'), findsOneWidget);
      expect(find.text('Demo only. No one was notified.'), findsOneWidget);
      expect(find.text('J. Reyes and L. Cruz were notified.'), findsNothing);
    });

    testWidgets('The case shows its title, Open status and officers', (
      tester,
    ) async {
      await openCaseAfterLink(tester);
      expect(find.text('Case Details'), findsOneWidget);
      expect(find.text('Fake loan app campaign'), findsOneWidget);
      expect(find.widgetWithText(InfoPill, 'Open'), findsOneWidget);
      expect(
        find.text('CASE-021 · Assigned: J. Reyes, L. Cruz'),
        findsOneWidget,
      );
    });

    testWidgets('The tiles are worked out from the reports', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openCaseAfterLink(tester);
      final Finder tiles = find.byType(CaseStatTiles);
      for (final text in ['3', 'Reports', '1', 'Anonymous', '9 days']) {
        expect(
          find.descendant(of: tiles, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      for (final label in ['3 Reports', '1 Anonymous', '9 days Date span']) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      handle.dispose();
    });

    testWidgets('Reports are listed with tags, reporters and the highlight', (
      tester,
    ) async {
      await openCaseAfterLink(tester);
      const expected = [
        (
          'ITP-2026-0131',
          'Fake loan app: upfront fee · Nov 12',
          'Anonymous reporter',
        ),
        ('ITP-2026-0098', 'Instant loan fee scam · Nov 10', 'Ana R.'),
        ('ITP-2026-0071', 'Loan app “release fee” · Nov 3', 'J. Cruz'),
      ];

      double previous = -1;
      for (final (reference, meta, reporter) in expected) {
        final Finder row = rowOf(reference);
        expect(row, findsOneWidget);
        final double top = tester.getTopLeft(row).dy;
        expect(top, greaterThan(previous));
        previous = top;
        for (final text in [reference, meta, reporter]) {
          expect(
            find.descendant(of: row, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
      }

      final ConfidencePill high = tester.widget(
        find.descendant(
          of: rowOf('ITP-2026-0131'),
          matching: find.byType(ConfidencePill),
        ),
      );
      expect(high.confidence, MatchConfidence.high);
      expect(
        find.descendant(
          of: rowOf('ITP-2026-0098'),
          matching: find.widgetWithText(TagPill, 'Original'),
        ),
        findsOneWidget,
      );
      final ConfidencePill medium = tester.widget(
        find.descendant(
          of: rowOf('ITP-2026-0071'),
          matching: find.byType(ConfidencePill),
        ),
      );
      expect(medium.confidence, MatchConfidence.medium);

      // Only the newly linked report is highlighted, and only it has a
      // lock: its reporter is anonymous.
      // Since S4 the row is a button: its fill is on its Material.
      Color fill(String reference) => tester
          .widget<Material>(
            find
                .descendant(
                  of: rowOf(reference),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color!;
      expect(fill('ITP-2026-0131'), AppColors.paleBlush);
      expect(fill('ITP-2026-0098'), Colors.transparent);
      expect(fill('ITP-2026-0071'), Colors.transparent);
      expect(
        find.descendant(
          of: find.byType(GroupedReportsCard),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Image &&
                (widget.image as AssetImage).assetName ==
                    'assets/icons/lock.png',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Officers and reporters stay distinct', (tester) async {
      await openCaseAfterLink(tester);
      final Finder rows = find.byType(GroupedReportsCard);
      // The officers appear in the case line, never as reporters.
      for (final officer in ['J. Reyes', 'L. Cruz']) {
        expect(
          find.descendant(of: rows, matching: find.textContaining(officer)),
          findsNothing,
        );
      }
      // The reporter J. Cruz is not the officer L. Cruz.
      expect(
        find.descendant(of: rows, matching: find.text('J. Cruz')),
        findsOneWidget,
      );
      expect(find.textContaining('Assigned: J. Reyes, L. Cruz'), findsOne);
    });

    testWidgets('Shared identifiers are shown for all three reports', (
      tester,
    ) async {
      await openCaseAfterLink(tester);
      expect(find.text('SHARED IN ALL 3 REPORTS'), findsOneWidget);
      expect(find.text('@fastloan.ph'), findsOneWidget);
      expect(find.text('fastloan-ph.example'), findsOneWidget);
    });

    testWidgets('Activity shows only this session, with the real time', (
      tester,
    ) async {
      final RelatedLinksSession session = await openCaseAfterLink(tester);
      final DateTime at = session.linkFor('ITP-2026-0098')!.confirmedAt;
      final String time =
          '${at.hour.toString().padLeft(2, '0')}:'
          '${at.minute.toString().padLeft(2, '0')}';

      final Finder card = find.byType(ActivityCard);
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      expect(find.text('ACTIVITY · THIS SESSION'), findsOneWidget);
      expect(find.text('Link confirmed · J. Reyes'), findsOneWidget);
      expect(find.text('ITP-2026-0131 added · Today $time'), findsOneWidget);
      expect(
        find.widgetWithText(DemoNote, 'Demo only. This activity is not saved.'),
        findsOneWidget,
      );

      // Nothing Figma shows that did not happen.
      for (final text in [
        'ACTIVITY · AUDIT TRAIL',
        'Personnel notified',
        'J. Reyes, L. Cruz · Today 10:42',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
    });

    testWidgets('Rows are read as one sentence each', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openCaseAfterLink(tester);
      expect(
        find.bySemanticsLabel(
          'ITP-2026-0131, High. Fake loan app: upfront fee, Nov 12. '
          'Reporter: Anonymous reporter. Newly linked in this session.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'ITP-2026-0098, Original. Instant loan fee scam, Nov 10. '
          'Reporter: Ana R..',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    // Since S4 each row opens its report; see report_access_test.dart and
    // anonymous_reporter_test.dart for the screens themselves.
    testWidgets('Each row is a button that opens its report', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openCaseAfterLink(tester);
      for (final reference in [
        'ITP-2026-0131',
        'ITP-2026-0098',
        'ITP-2026-0071',
      ]) {
        final Finder row = rowOf(reference);
        expect(
          find.descendant(of: row, matching: find.byType(InkWell)),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(row),
          isSemantics(isButton: true, hasTapAction: true),
        );
        expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
      }
      handle.dispose();
    });
  });

  group('Navigation', () {
    testWidgets('Records is selected; Back reaches the dashboard', (
      tester,
    ) async {
      await openCaseAfterLink(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.records,
      );
      final PersonnelTopBar bar = tester.widget(find.byType(PersonnelTopBar));
      bar.onBack();
      await tester.pumpAndSettle();
      expectOnlyDashboard();
      expect(find.byType(CaseDetailsView, skipOffstage: false), findsNothing);
    });

    testWidgets('Home, tapped twice, leaves exactly one dashboard', (
      tester,
    ) async {
      await openCaseAfterLink(tester);
      await doubleTap(tester, homeIcon());
      expectOnlyDashboard();
      expect(find.byType(CaseDetailsView, skipOffstage: false), findsNothing);
    });

    testWidgets('Another tab clears to the dashboard', (tester) async {
      await openCaseAfterLink(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      expect(find.byType(CaseDetailsView, skipOffstage: false), findsNothing);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('+ Add report opens its placeholder once', (tester) async {
      await openCaseAfterLink(tester);
      await doubleTap(tester, find.text('+ Add report'));
      expect(find.widgetWithText(AppBar, 'Add Report'), findsOneWidget);
      expect(find.byType(RoutePlaceholder), findsOneWidget);
      await back(tester);
      expect(caseScreen, findsOneWidget);
    });
  });

  testWidgets('Opened with nothing linked, the numbers follow the data', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRouter.onGenerateRoute,
        onGenerateInitialRoutes: (_) => [
          AppRouter.onGenerateRoute(
            const RouteSettings(name: AppRoutes.caseDetails),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CaseUpdatedBanner), findsNothing);
    expect(rowOf('ITP-2026-0131'), findsNothing);
    expect(find.byType(GroupedReportRow), findsNWidgets(2));
    final Finder tiles = find.byType(CaseStatTiles);
    for (final text in ['2', '0', '7 days']) {
      expect(find.descendant(of: tiles, matching: find.text(text)), findsOne);
    }
    expect(find.text('SHARED IN ALL 2 REPORTS'), findsOneWidget);
    expect(find.text('Nothing has changed in this session.'), findsOneWidget);
  });

  group('Controller', () {
    Future<CaseDetailsController> controllerAt(
      WidgetTester tester,
      DateTime now,
    ) async {
      final RelatedLinksSession session = RelatedLinksSession()
        ..link(
          'ITP-2026-0098',
          CaseLink(
            caseNumber: 'CASE-021',
            addedReference: 'ITP-2026-0131',
            confirmedBy: 'J. Reyes',
            confirmedAt: DateTime(2026, 11, 27, 10, 42),
          ),
        );
      addTearDown(session.dispose);
      final GlobalKey<NavigatorState> key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: key, home: const SizedBox()),
      );
      final CaseDetailsController controller = CaseDetailsController(
        key.currentState!,
        session,
        sampleIncidentCases['CASE-021']!,
        clock: () => now,
      );
      addTearDown(controller.dispose);
      return controller;
    }

    testWidgets('Same day: "Today" with the confirmation time', (tester) async {
      final CaseDetailsController controller = await controllerAt(
        tester,
        DateTime(2026, 11, 27, 18, 5),
      );
      expect(controller.activity, hasLength(1));
      expect(controller.activity.single.title, 'Link confirmed · J. Reyes');
      expect(
        controller.activity.single.detail,
        'ITP-2026-0131 added · Today 10:42',
      );
      expect(controller.incidentCase.reportCount, 3);
      expect(controller.incidentCase.anonymousCount, 1);
      expect(controller.incidentCase.dateSpanLabel, '9 days');
    });

    testWidgets('Another day: the date and the time', (tester) async {
      final CaseDetailsController controller = await controllerAt(
        tester,
        DateTime(2026, 11, 28, 9),
      );
      expect(
        controller.activity.single.detail,
        'ITP-2026-0131 added · Nov 27, 10:42',
      );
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
      testWidgets('No overflow or broken words: $name', (tester) async {
        await loadInter(tester);
        await openCaseAfterLink(tester, size: layout.$1, textScale: layout.$2);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, caseScreen);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, caseScreen);
      });
    });

    testWidgets('At 390 the tiles sit in one row', (tester) async {
      await loadInter(tester);
      await openCaseAfterLink(tester);
      final Finder tiles = find.byType(CaseStatTiles);
      final double reports = tester
          .getCenter(find.descendant(of: tiles, matching: find.text('Reports')))
          .dy;
      final double span = tester
          .getCenter(
            find.descendant(of: tiles, matching: find.text('Date span')),
          )
          .dy;
      expect(reports, span);
    });

    testWidgets('With very large text the tiles stack', (tester) async {
      await loadInter(tester);
      await openCaseAfterLink(tester, size: const Size(320, 568), textScale: 3);
      final Finder tiles = find.byType(CaseStatTiles);
      await tester.ensureVisible(tiles);
      await tester.pumpAndSettle();
      expect(
        tester
            .getCenter(
              find.descendant(of: tiles, matching: find.text('Reports')),
            )
            .dy,
        lessThan(
          tester
              .getCenter(
                find.descendant(of: tiles, matching: find.text('Date span')),
              )
              .dy,
        ),
      );
    });

    testWidgets('+ Add report can be tapped 44 tall', (tester) async {
      await openCaseAfterLink(tester);
      final Size size = tester.getSize(
        find.ancestor(
          of: find.text('+ Add report'),
          matching: find.byType(InkWell),
        ),
      );
      expect(size.height, greaterThanOrEqualTo(44));
    });
  });
}
