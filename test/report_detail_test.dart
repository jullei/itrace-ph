import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/models/sample_personnel_data.dart';
import 'package:itraceph/slot5_incident_management/models/sample_report_details.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_tile.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/personnel_button.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_filter_chip.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_summary_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/reporter_card.dart';

final Finder detail = find.byType(ReportDetailView);
final Finder backArrow = find.descendant(
  of: find.byType(PersonnelTopBar),
  matching: find.byType(InkResponse),
);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Future<void> openDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [
        AppRouter.onGenerateRoute(
          const RouteSettings(name: AppRoutes.personnelDashboard),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> doubleTap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.tap(target, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Opens ITP-2026-0124 from the dashboard.
Future<void> openDetail(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await doubleTap(tester, find.text('Review Report').first);
  expect(detail, findsOneWidget);
}

/// Opens ITP-2026-0124 from the report list.
Future<void> openDetailFromList(WidgetTester tester) async {
  await openDashboard(tester);
  await doubleTap(tester, inNav('Reports'));
  await doubleTap(tester, find.text('Review Report').first);
  expect(detail, findsOneWidget);
}

/// Exactly one dashboard, with nothing left above or hidden.
void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [IncidentReportsView, ReportDetailView]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
}

/// The dashboard must still open its tabs and reports.
Future<void> expectDashboardResponds(WidgetTester tester) async {
  await doubleTap(tester, inNav('Records'));
  expect(find.widgetWithText(AppBar, 'Incident Records'), findsOneWidget);
  await back(tester);
  await doubleTap(tester, find.text('Review Report').first);
  expect(detail, findsOneWidget);
  await back(tester);
  expectOnlyDashboard();
}

void main() {
  group('Opening', () {
    testWidgets('From the dashboard, and both back actions return', (
      tester,
    ) async {
      await openDetail(tester);
      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expectOnlyDashboard();

      await doubleTap(tester, find.text('Review Report').first);
      expect(detail, findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    testWidgets('From the list, and back keeps its filter and search', (
      tester,
    ) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Reports'));
      await tester.tap(find.widgetWithText(ReportFilterChip, 'New'));
      await tester.enterText(find.byType(TextField), 'gabrielle');
      await tester.pumpAndSettle();
      await doubleTap(tester, find.text('Review Report'));
      expect(detail, findsOneWidget);

      await tester.tap(backArrow);
      await tester.pumpAndSettle();
      expect(find.byType(IncidentReportsView), findsOneWidget);
      expect(find.text('gabrielle'), findsOneWidget);
      expect(find.byType(ReportListCard), findsOneWidget);
      expect(
        tester
            .widgetList<ReportFilterChip>(find.byType(ReportFilterChip))
            .singleWhere((chip) => chip.isSelected)
            .label,
        'New',
      );
    });

    testWidgets('Missing or unknown reports show a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [null, 'ITP-0000', 42, 'ITP-2026-0123']) {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            onGenerateInitialRoutes: (_) => [
              AppRouter.onGenerateRoute(
                RouteSettings(
                  name: AppRoutes.reportDetail,
                  arguments: argument,
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(detail, findsNothing);
        expect(find.widgetWithText(AppBar, 'Report Detail'), findsOneWidget);
      }
    });

    test('Sample details exist only for 0124, which is a real report', () {
      expect(sampleReportDetails.keys, ['ITP-2026-0124']);
      for (final MapEntry(key: key, value: value)
          in sampleReportDetails.entries) {
        expect(value.reference, key);
        expect(
          sampleReports.where((report) => report.reference == key),
          hasLength(1),
        );
      }
    });
  });

  testWidgets('Matches the Figma text', (tester) async {
    await openDetail(tester);
    List<String?> textsIn(Type type) => [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: find.byType(type), matching: find.byType(Text)),
      ))
        text.data,
    ];

    expect(textsIn(PersonnelTopBar), ['ITP-2026-0124']);
    expect(textsIn(ReportSummaryCard), [
      'Online selling scam',
      'New',
      'Online selling scam · Submitted Nov 21, 2026',
      'Paid ₱4,800 via e-wallet for a pre-loved camera. Seller blocked me '
          'right after payment and stopped replying.',
      'Incident: Nov 21, 2026, 8:15 PM · Facebook Marketplace, Quezon City',
    ]);
    expect(textsIn(ReporterCard), [
      'Gabrielle Lim',
      'gabrielle.lim@email.com · +63 917 123 4567',
      'Reporting User · Verified email',
    ]);
    expect(textsIn(EvidenceTile), [
      'Chat screenshot',
      'Payment receipt',
      'Seller profile',
    ]);
    expect(textsIn(PersonnelButton), [
      'Request Additional Information',
      'Reject Report',
      'Verify Report',
      'View incident history',
    ]);
    for (final text in [
      'Reporting user',
      'Evidence (4)',
      'Review all',
      'Review actions',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  const Map<String, String> actions = {
    'Review all': 'Evidence Review',
    'Request Additional Information': 'Request Additional Information',
    'Reject Report': 'Reject Report',
    'Verify Report': 'Verify Report',
    'View incident history': 'Incident History',
  };

  actions.forEach((label, title) {
    testWidgets('$label opens its placeholder once, and back returns', (
      tester,
    ) async {
      await openDetail(tester);
      await doubleTap(tester, find.text(label));
      expect(find.widgetWithText(AppBar, title), findsOneWidget);
      expect(find.text('Not implemented yet'), findsOneWidget);

      await back(tester);
      expect(detail, findsOneWidget);
    });
  });

  testWidgets('Only the arrow, link and buttons are tappable', (tester) async {
    await openDetail(tester);
    for (final Type type in [ReportSummaryCard, ReporterCard, EvidenceTile]) {
      expect(
        find.descendant(
          of: find.byType(type),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNothing,
      );
    }
    expect(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.bySubtype<InkResponse>(),
      ),
      findsNWidgets(6),
    );
  });

  group('Tabs', () {
    final Map<String, Future<void> Function(WidgetTester)> entries = {
      'dashboard': openDetail,
      'list': openDetailFromList,
    };
    const Map<String, String> tabs = {
      'Records': 'Incident Records',
      'Related': 'Related Incidents',
      'Access': 'Manage Evidence & Access',
    };

    entries.forEach((from, open) {
      tabs.forEach((label, title) {
        testWidgets('$label, opened from the $from, clears to the dashboard', (
          tester,
        ) async {
          await open(tester);
          await doubleTap(tester, inNav(label));
          expect(find.widgetWithText(AppBar, title), findsOneWidget);
          for (final Type page in [IncidentReportsView, ReportDetailView]) {
            expect(find.byType(page, skipOffstage: false), findsNothing);
          }

          await back(tester);
          expectOnlyDashboard();
          await expectDashboardResponds(tester);
        });
      });

      testWidgets('Home, opened from the $from, returns to the dashboard', (
        tester,
      ) async {
        await open(tester);
        await doubleTap(tester, inNav('Home'));
        expectOnlyDashboard();
        await expectDashboardResponds(tester);
      });
    });

    testWidgets('Reports is selected and stays here', (tester) async {
      await openDetailFromList(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.reports,
      );
      await doubleTap(tester, inNav('Reports'));
      expect(detail, findsOneWidget);
    });
  });

  testWidgets('Buttons match the Figma sizes', (tester) async {
    await openDetail(tester);
    final Iterable<double> heights = [
      // The test font is wider than Inter, so the first label wraps here.
      for (int i = 1; i < 4; i++)
        tester.getSize(find.byType(PersonnelButton).at(i)).height,
    ];
    expect(heights, [47, 44, 47]);
    expect(
      tester.getSize(find.byType(EvidenceTile).first),
      const Size(114, 64),
    );
  });

  const Map<String, (Size, double)> screens = {
    '390x844': (Size(390, 844), 1),
    '412x915': (Size(412, 915), 1),
    '360x640': (Size(360, 640), 1),
    '320x568': (Size(320, 568), 1),
    'large text': (Size(390, 844), 1.5),
  };

  screens.forEach((name, screen) {
    testWidgets('No overflow, and the last button clears the nav: $name', (
      tester,
    ) async {
      await openDetail(tester, size: screen.$1, textScale: screen.$2);
      expect(tester.takeException(), isNull);

      final Finder last = find.byType(PersonnelButton).last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(last).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(PersonnelBottomNav)).top),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
