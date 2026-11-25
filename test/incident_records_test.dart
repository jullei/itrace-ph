import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/slot5_incident_management/models/sample_incident_records.dart';
import 'package:itraceph/slot5_incident_management/models/sample_personnel_data.dart';
import 'package:itraceph/slot5_incident_management/views/evidence_review_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_reports_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_dashboard_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_detail_view.dart';
import 'package:itraceph/slot5_incident_management/views/verify_report_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_list_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/report_search_field.dart';

const List<String> allNumbers = [
  'INC-00131',
  'INC-00122',
  'INC-00121',
  'INC-00115',
  'INC-00112',
  'INC-00097',
];

final Finder records = find.byType(IncidentRecordsView);
final Finder searchField = find.byType(TextField);
final Finder empty = find.text('No records found');
final Finder placeholder = find.widgetWithText(AppBar, 'Incident Management');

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

Future<void> openRecords(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await openDashboard(tester, size: size, textScale: textScale);
  await doubleTap(tester, inNav('Records'));
  expect(records, findsOneWidget);
}

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(searchField, text);
  await tester.pumpAndSettle();
}

/// INC- numbers of the records shown, in order.
List<String?> shown(WidgetTester tester) => [
  for (final card in tester.widgetList<ReportListCard>(
    find.byType(ReportListCard),
  ))
    card.incidentNumber,
];

void expectResults(WidgetTester tester, List<String> numbers) {
  expect(shown(tester), numbers);
  expect(empty, numbers.isEmpty ? findsOneWidget : findsNothing);
}

void expectOnlyDashboard() {
  expect(find.byType(PersonnelDashboardView), findsOneWidget);
  for (final Type page in [
    IncidentRecordsView,
    IncidentReportsView,
    ReportDetailView,
    EvidenceReviewView,
    VerifyReportView,
  ]) {
    expect(find.byType(page, skipOffstage: false), findsNothing);
  }
}

void main() {
  group('Navigation', () {
    final Map<String, Finder> entries = {
      'Records tab': inNav('Records'),
      'Manage Incident Records': find.text('Manage Incident Records'),
    };

    entries.forEach((name, target) {
      testWidgets('$name opens the records once, and back returns', (
        tester,
      ) async {
        await openDashboard(tester);
        await doubleTap(tester, target);
        expect(records, findsOneWidget);
        await back(tester);
        expectOnlyDashboard();

        // The dashboard must still respond.
        await doubleTap(tester, target);
        expect(records, findsOneWidget);
      });
    });

    final Map<Type, Future<void> Function(WidgetTester)> pages = {
      IncidentReportsView: (tester) async {
        await doubleTap(tester, inNav('Reports'));
      },
      ReportDetailView: (tester) async {
        await doubleTap(tester, find.text('Review Report').first);
      },
      EvidenceReviewView: (tester) async {
        await doubleTap(tester, find.text('Review Report').first);
        await doubleTap(tester, find.text('Review all'));
      },
      VerifyReportView: (tester) async {
        await doubleTap(tester, inNav('Reports'));
        await doubleTap(tester, find.text('Review Report').first);
        await doubleTap(tester, find.text('Verify Report'));
      },
    };

    pages.forEach((page, open) {
      testWidgets('Records tab on $page clears to the dashboard', (
        tester,
      ) async {
        await openDashboard(tester);
        await open(tester);
        expect(find.byType(page), findsOneWidget);

        await doubleTap(tester, inNav('Records'));
        expect(records, findsOneWidget);
        expect(find.byType(page, skipOffstage: false), findsNothing);
        await back(tester);
        expectOnlyDashboard();
        await doubleTap(tester, inNav('Reports'));
        expect(find.byType(IncidentReportsView), findsOneWidget);
      });
    });

    testWidgets('Reports tab opens the reports, and back skips records', (
      tester,
    ) async {
      await openRecords(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(IncidentReportsView), findsOneWidget);
      await back(tester);
      expectOnlyDashboard();
    });

    const Map<String, String> tabs = {
      'Related': 'Related Incidents',
      'Access': 'Manage Evidence & Access',
    };

    tabs.forEach((label, title) {
      testWidgets('$label opens its placeholder above the dashboard', (
        tester,
      ) async {
        await openRecords(tester);
        await doubleTap(tester, inNav(label));
        expect(find.widgetWithText(AppBar, title), findsOneWidget);
        await back(tester);
        expectOnlyDashboard();
        await doubleTap(tester, inNav('Records'));
        expect(records, findsOneWidget);
      });
    });

    testWidgets('Home returns to the dashboard, which still responds', (
      tester,
    ) async {
      await openRecords(tester);
      await doubleTap(tester, inNav('Home'));
      expectOnlyDashboard();
      await doubleTap(tester, inNav('Records'));
      expect(records, findsOneWidget);
    });

    testWidgets('Records is selected and stays here', (tester) async {
      await openRecords(tester);
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.records,
      );
      await doubleTap(tester, inNav('Records'));
      expect(records, findsOneWidget);
    });

    for (int i = 0; i < allNumbers.length; i++) {
      // This record has a real screen, tested separately.
      if (allNumbers[i] == 'INC-00122') continue;

      testWidgets('Open record opens the placeholder once: ${allNumbers[i]}', (
        tester,
      ) async {
        await openRecords(tester);
        await doubleTap(tester, find.text('Open record').at(i));
        expect(placeholder, findsOneWidget);
        expect(find.text('Not implemented yet'), findsOneWidget);
        expect(
          ModalRoute.of(
            tester.element(find.text('Not implemented yet')),
          )!.settings.arguments,
          allNumbers[i],
        );
        await back(tester);
        expect(records, findsOneWidget);
      });
    }

    testWidgets('Search stays after a record, and resets when reopened', (
      tester,
    ) async {
      await openRecords(tester);
      await search(tester, 'investment');
      await doubleTap(tester, find.text('Open record').first);
      expect(placeholder, findsOneWidget);
      await back(tester);
      expect(find.text('investment'), findsOneWidget);
      expectResults(tester, ['INC-00121', 'INC-00112']);

      await back(tester);
      await doubleTap(tester, inNav('Records'));
      expect(find.text('investment'), findsNothing);
      expectResults(tester, allNumbers);
    });

    testWidgets('Only Open record is tappable in a card', (tester) async {
      await openRecords(tester);
      expect(
        find.descendant(
          of: find.byType(ReportListCard),
          matching: find.bySubtype<InkResponse>(),
        ),
        findsNWidgets(allNumbers.length),
      );
    });
  });

  group('Content', () {
    const List<List<String>> cards = [
      [
        'Other',
        'Verified',
        'Fake loan app: upfront fee',
        'Offered an instant loan, then asked for a ₱1,500 processing fee '
            'before release.',
        'ITP-2026-0131 · INC-00131 · Nov 12, 2026 · Anonymous reporter',
        '3 files · Priority: High',
        'Open record',
      ],
      [
        'Identity theft',
        'Verified',
        'Identity theft',
        'Someone opened a loan app account using my name and government ID.',
        'ITP-2026-0122 · INC-00122 · Nov 19, 2026 · Ana Reyes',
        '3 files · Priority: High',
        'Open record',
      ],
      [
        'Investment scam',
        'Verified',
        'Investment scam',
        'Invited into a crypto group promising 30% weekly returns. Lost '
            '₱25,000.',
        'ITP-2026-0121 · INC-00121 · Nov 18, 2026 · Paolo Santos',
        '5 files',
        'Open record',
      ],
      [
        'Identity theft',
        'Closed',
        'Hacked social account',
        'Account taken over after a fake login page.',
        'ITP-2026-0115 · INC-00115 · Nov 10, 2026 · Jon Bautista',
        '2 files',
        'Open record',
      ],
      [
        'Investment scam',
        'Verified',
        'Fake investment',
        'Invited to a Telegram group promising 30% weekly returns. Sent '
            '₱12,000 and could not withdraw.',
        'ITP-2026-0112 · INC-00112 · Nov 3, 2026 · Gabrielle Lim',
        '3 files',
        'Open record',
      ],
      [
        'Online selling scam',
        'Resolved',
        'Unreceived online order',
        'Paid for a pre-loved laptop that never arrived. The seller blocked '
            'me.',
        'ITP-2026-0097 · INC-00097 · Oct 21, 2026 · Gabrielle Lim',
        '2 files',
        'Open record',
      ],
    ];

    testWidgets('Matches the Figma text in order', (tester) async {
      await openRecords(tester);
      for (final text in [
        'Incident Records',
        'Verified incidents with an INC- record',
        'Search INC-, ITP- or title',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.byType(ReportListCard), findsNWidgets(cards.length));
      for (int i = 0; i < cards.length; i++) {
        final Iterable<Text> texts = tester.widgetList<Text>(
          find.descendant(
            of: find.byType(ReportListCard).at(i),
            matching: find.byType(Text),
          ),
        );
        expect([for (final text in texts) text.data], cards[i]);
      }
    });

    testWidgets('First card touches the search box, as in Figma', (
      tester,
    ) async {
      await openRecords(tester);
      expect(
        tester.getRect(find.byType(ReportListCard).first).top,
        tester.getRect(find.byType(ReportSearchField)).bottom,
      );
    });

    test('Records are separate from the reports', () {
      expect(
        [for (final report in sampleReports) report.reference],
        [
          'ITP-2026-0124',
          'ITP-2026-0123',
          'ITP-2026-0122',
          'ITP-2026-0121',
          'ITP-2026-0119',
          'ITP-2026-0115',
        ],
      );
      expect(
        [for (final count in sampleStatusCounts) count.count],
        [2, 2, 1, 5, 1, 1],
      );
      expect([
        for (final record in sampleIncidentRecords) record.incidentNumber,
      ], allNumbers);
      expect(
        sampleIncidentRecords.any(
          (record) => record.report.reference == 'ITP-2026-0124',
        ),
        isFalse,
      );
    });

    testWidgets('The Reports list is unchanged', (tester) async {
      await openDashboard(tester);
      await doubleTap(tester, inNav('Reports'));
      expect(find.byType(ReportListCard), findsNWidgets(6));
      expect(find.text('Review Report'), findsNWidgets(6));
      expect(find.textContaining('INC-'), findsNothing);
      expect(find.text('Search ID, title, user or category'), findsOneWidget);
    });
  });

  group('Search', () {
    const Map<String, List<String>> searches = {
      'INC-00115': ['INC-00115'],
      'inc-00097': ['INC-00097'],
      'ITP-2026-0131': ['INC-00131'],
      'itp-2026-0112': ['INC-00112'],
      'hacked social': ['INC-00115'],
      'UNRECEIVED': ['INC-00097'],
      '  fake loan  ': ['INC-00131'],
      'identity theft': ['INC-00122'],
      'investment': ['INC-00121', 'INC-00112'],
      // Names, including the anonymous reporter, are not searched.
      'gabrielle': [],
      'anonymous': [],
      'ana reyes': [],
      // Categories, descriptions, statuses and dates are not searched.
      'online selling': [],
      'other': [],
      'telegram': [],
      'closed': [],
      'nov 19': [],
      // Symbols are plain text, not patterns.
      '.*': [],
      '   ': allNumbers,
    };

    searches.forEach((text, numbers) {
      testWidgets('"$text" finds ${numbers.length}', (tester) async {
        await openRecords(tester);
        await search(tester, text);
        expectResults(tester, numbers);
        await search(tester, '');
        expectResults(tester, allNumbers);
      });
    });
  });

  group('Layout', () {
    testWidgets('Usable with the keyboard open', (tester) async {
      await openRecords(tester, size: const Size(360, 640));
      await tester.tap(searchField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await search(tester, 'investment');
      expect(tester.takeException(), isNull);
      expect(tester.getRect(searchField).bottom, lessThan(640 - 300));

      final Finder last = find.text('Open record').last;
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(640 - 300));
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(placeholder, findsOneWidget);
    });

    const Map<String, (Size, double)> screens = {
      '390x844': (Size(390, 844), 1),
      '412x915': (Size(412, 915), 1),
      '360x640': (Size(360, 640), 1),
      '320x568': (Size(320, 568), 1),
      'large text': (Size(390, 844), 1.5),
      'landscape': (Size(844, 390), 1),
    };

    screens.forEach((name, screen) {
      testWidgets('No overflow, and the last card clears the nav: $name', (
        tester,
      ) async {
        await openRecords(tester, size: screen.$1, textScale: screen.$2);
        expect(tester.takeException(), isNull);
        await search(tester, 'nothing here');
        expect(tester.takeException(), isNull);
        await search(tester, '');

        final Finder last = find.byType(ReportListCard).last;
        await tester.ensureVisible(find.text('Open record').last);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -5000),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(last).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byType(PersonnelBottomNav)).top,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    });
  });
}
