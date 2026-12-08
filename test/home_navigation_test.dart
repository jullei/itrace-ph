import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/views/evidence_review_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_history_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_management_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/internal_notes_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/progress_monitoring_view.dart';
import 'package:itraceph/slot5_incident_management/views/record_details_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/verify_report_view.dart';

import 'earlier_management_helpers.dart';

/// The Home icon's tap area in the top bar.
final Finder home = find.ancestor(
  of: find.descendant(
    of: find.byType(PersonnelTopBar),
    matching: find.byIcon(Icons.home_outlined),
  ),
  matching: find.byType(InkResponse),
);

final Finder backArrow = find.ancestor(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName ==
            'assets/icons/arrow_left_32.png',
  ),
  matching: find.byType(InkResponse),
);

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Future<void> doubleTap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.tap(target, warnIfMissed: false);
  await tester.pumpAndSettle();
}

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

/// How to reach each screen, and the screen Back returns to.
///
/// 5.3 Report Detail is not here: in Figma its arrow is Back to Home and it
/// has no Home icon. It is tested below.
final Map<Type, (Future<void> Function(WidgetTester), Type)> screens = {
  EvidenceReviewView: (
    (tester) async {
      await doubleTap(tester, inNav('Reports'));
      await doubleTap(tester, find.text('Review Report').first);
      await doubleTap(tester, find.text('Review All'));
    },
    ReportDetailView,
  ),
  VerifyReportView: (
    (tester) async {
      await doubleTap(tester, inNav('Reports'));
      await doubleTap(tester, find.text('Review Report').first);
      await doubleTap(tester, find.text('Start Review'));
      await doubleTap(tester, find.text('Verify Report'));
    },
    ReportDetailView,
  ),
  // Figma 5.20, what "Open record" opens.
  RecordDetailsView: (
    (tester) async {
      await doubleTap(tester, inNav('Records'));
      await doubleTap(tester, find.text('Open record').at(1));
    },
    IncidentRecordsView,
  ),
  IncidentManagementView: (
    (tester) async {
      await doubleTap(tester, inNav('Records'));
      await openEarlierManagement(tester);
    },
    IncidentRecordsView,
  ),
  InternalNotesView: (
    (tester) async {
      await doubleTap(tester, inNav('Records'));
      await openEarlierManagement(tester);
      await doubleTap(tester, find.text('Internal notes'));
    },
    IncidentManagementView,
  ),
  ProgressMonitoringView: (
    (tester) async {
      await doubleTap(tester, inNav('Records'));
      await openEarlierManagement(tester);
      await doubleTap(tester, find.text('Monitor progress'));
    },
    IncidentManagementView,
  ),
  IncidentHistoryView: (
    (tester) async {
      await doubleTap(tester, inNav('Records'));
      await openEarlierManagement(tester);
      await doubleTap(tester, find.text('Incident history'));
    },
    IncidentManagementView,
  ),
};

/// Exactly one dashboard, with nothing left above it or hidden.
void expectOnlyDashboard(WidgetTester tester) {
  expect(
    find.byType(PersonnelDashboardView, skipOffstage: false),
    findsOneWidget,
  );
  for (final Type type in [
    ...screens.keys,
    ReportDetailView,
    IncidentReportsView,
  ]) {
    expect(find.byType(type, skipOffstage: false), findsNothing);
  }
  expect(find.byType(IncidentRecordsView, skipOffstage: false), findsNothing);
  expect(
    tester
        .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
        .selectedTab,
    PersonnelTab.home,
  );
}

void main() {
  screens.forEach((type, entry) {
    final (Future<void> Function(WidgetTester) open, Type previous) = entry;

    group('$type', () {
      testWidgets('Home, tapped twice, leaves exactly one dashboard', (
        tester,
      ) async {
        await openDashboard(tester);
        await open(tester);
        expect(find.byType(type), findsOneWidget);
        await doubleTap(tester, home);
        expectOnlyDashboard(tester);

        // The dashboard still works afterwards.
        await doubleTap(tester, inNav('Records'));
        expect(find.byType(IncidentRecordsView), findsOneWidget);
      });

      testWidgets('Back still goes one level at a time', (tester) async {
        await openDashboard(tester);
        await open(tester);
        await tester.tap(backArrow);
        await tester.pumpAndSettle();
        expect(find.byType(previous), findsOneWidget);
        expect(find.byType(type, skipOffstage: false), findsNothing);
      });

      testWidgets('Home is a 44 x 44 button that leaves the bar unchanged', (
        tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await openDashboard(tester);
        await open(tester);
        final Rect area = tester.getRect(home);
        final Rect bar = tester.getRect(find.byType(PersonnelTopBar));
        expect(area.width, greaterThanOrEqualTo(44));
        expect(area.height, greaterThanOrEqualTo(44));
        expect(area.right, bar.right);
        final Rect title = tester.getRect(
          find.descendant(
            of: find.byType(PersonnelTopBar),
            matching: find.byType(Text),
          ),
        );
        // Home adds no height: padding 6 + 12 around the taller of the
        // 32 px icons and the title (50 with Inter; the wider test font
        // may wrap a title).
        expect(bar.height, 18 + (title.height > 32 ? title.height : 32));
        // The title stays centered on the screen.
        expect(title.center.dx, closeTo(390 / 2, 0.5));
        expect(
          tester.getSemantics(home),
          isSemantics(
            label: 'Back to dashboard',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('The edge of the tap area works too', (tester) async {
        await openDashboard(tester);
        await open(tester);
        final Rect area = tester.getRect(home);
        final Offset edge = Offset(area.left + 2, area.top + 2);
        await tester.tapAt(edge);
        await tester.pumpAndSettle();
        expectOnlyDashboard(tester);
      });
    });
  });

  /// Figma's "Back to Home" arrow on 5.3 and 5.10. Needs semantics on.
  Finder backToHome() => find.bySemanticsLabel('Back to Home');

  final Map<String, Future<void> Function(WidgetTester)> backToHomeScreens = {
    '5.3 Report Detail, from the Reports list': (tester) async {
      await doubleTap(tester, inNav('Reports'));
      await doubleTap(tester, find.text('Review Report').first);
      expect(find.byType(ReportDetailView), findsOneWidget);
    },
    '5.3 Report Detail, from the dashboard': (tester) async {
      await doubleTap(tester, find.text('Review Report').first);
      expect(find.byType(ReportDetailView), findsOneWidget);
    },
    '5.10 Incident Records': (tester) async {
      await doubleTap(tester, inNav('Records'));
      expect(find.byType(IncidentRecordsView), findsOneWidget);
    },
  };

  backToHomeScreens.forEach((name, open) {
    group('Back to Home on $name', () {
      testWidgets('Tapped twice, it leaves exactly one dashboard', (
        tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await openDashboard(tester);
        await open(tester);
        expect(
          tester.getSemantics(backToHome()),
          isSemantics(
            label: 'Back to Home',
            isButton: true,
            hasTapAction: true,
          ),
        );
        await doubleTap(tester, backToHome());
        expectOnlyDashboard(tester);
        handle.dispose();
      });

      testWidgets('It is the Figma arrow, with no extra Home icon', (
        tester,
      ) async {
        await openDashboard(tester);
        await open(tester);
        expect(backArrow, findsOneWidget);
        expect(home, findsNothing);
        expect(tester.getSize(backArrow).width, greaterThanOrEqualTo(32));
      });
    });
  });

  testWidgets('5.10 Back to Home has a 44 x 44 tap area', (tester) async {
    await openDashboard(tester);
    await doubleTap(tester, inNav('Records'));
    final Rect area = tester.getRect(backArrow);
    expect(area.width, greaterThanOrEqualTo(44));
    expect(area.height, greaterThanOrEqualTo(44));
    await tester.tapAt(area.bottomRight - const Offset(2, 2));
    await tester.pumpAndSettle();
    expectOnlyDashboard(tester);
  });

  testWidgets('5.3 system Back still returns to the Reports list', (
    tester,
  ) async {
    await openDashboard(tester);
    await doubleTap(tester, inNav('Reports'));
    await doubleTap(tester, find.text('Review Report').first);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(IncidentReportsView), findsOneWidget);
  });

  testWidgets('Screens without a top bar have no Home icon', (tester) async {
    await openDashboard(tester);
    expect(home, findsNothing);
    await doubleTap(tester, inNav('Reports'));
    expect(home, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await doubleTap(tester, inNav('Records'));
    expect(home, findsNothing);
  });

  testWidgets('Large text keeps the bar tidy: 320 at 2x', (tester) async {
    await openDashboard(tester, size: const Size(320, 568), textScale: 2);
    await doubleTap(tester, inNav('Records'));
    await openEarlierManagement(tester);
    await doubleTap(tester, find.text('Monitor progress'));
    expect(tester.takeException(), isNull);
    final Rect title = tester.getRect(
      find.descendant(
        of: find.byType(PersonnelTopBar),
        matching: find.byType(Text),
      ),
    );
    // The wrapped title never runs under the Home icon.
    expect(title.right, lessThanOrEqualTo(tester.getRect(home).left + 12));
    await doubleTap(tester, home);
    expectOnlyDashboard(tester);
  });
}
