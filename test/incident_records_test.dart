import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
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
import 'package:itraceph/slot6_access_control_connection_detection/views/related_incidents_view.dart';
import 'package:itraceph/slot5_incident_management/views/personnel_access_view.dart';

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
        await doubleTap(tester, find.text('Review All'));
      },
      VerifyReportView: (tester) async {
        await doubleTap(tester, inNav('Reports'));
        await doubleTap(tester, find.text('Review Report').first);
        await doubleTap(tester, find.text('Start Review'));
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

    final Map<String, Finder> tabs = {
      'Related': find.byType(RelatedIncidentsView),
      // The Access tab opens Figma 5.12 Personnel Access, not 6.10.
      'Access': find.byType(PersonnelAccessView),
    };

    tabs.forEach((label, page) {
      testWidgets('$label opens its page above the dashboard', (tester) async {
        await openRecords(tester);
        await doubleTap(tester, inNav(label));
        expect(page, findsOneWidget);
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
      await search(tester, 'crypto');
      await doubleTap(tester, find.text('Open record').first);
      expect(placeholder, findsOneWidget);
      await back(tester);
      expect(find.text('crypto'), findsOneWidget);
      expectResults(tester, ['INC-00121']);

      await back(tester);
      await doubleTap(tester, inNav('Records'));
      expect(find.text('crypto'), findsNothing);
      expectResults(tester, allNumbers);
    });

    testWidgets('Each card is one button', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await openRecords(tester);
      final Finder cards = find.byType(ReportListCard);
      for (final type in [InkResponse, GestureDetector]) {
        // InkWell contains the only GestureDetector.
        expect(
          find.descendant(
            of: cards,
            matching: type == InkResponse
                ? find.bySubtype<InkResponse>()
                : find.byType(GestureDetector),
          ),
          findsNWidgets(allNumbers.length),
        );
      }

      // Screen readers get a single button with all the text.
      final SemanticsNode node = tester.getSemantics(cards.at(0));
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      expect(node.childrenCount, 0);
      for (final text in [
        'Fake loan app: upfront fee',
        'Verified',
        'INC-00131',
        'Open record',
      ]) {
        expect(node.label, contains(text));
      }
      handle.dispose();
    });

    // Edges and corners, not only the action label.
    const Map<String, Alignment> spots = {
      'top left': Alignment(-0.9, -0.8),
      'top right': Alignment(0.9, -0.8),
      'center': Alignment.center,
      'bottom left': Alignment(-0.9, 0.8),
      'bottom right': Alignment(0.9, 0.8),
    };

    spots.forEach((name, spot) {
      testWidgets('Tapping a card at the $name opens its page once', (
        tester,
      ) async {
        await openRecords(tester);
        final Offset point = spot.withinRect(
          tester.getRect(find.byType(ReportListCard).at(0)),
        );
        await tester.tapAt(point);
        await tester.tapAt(point);
        await tester.pumpAndSettle();
        expect(placeholder, findsOneWidget);
        expect(
          ModalRoute.of(
            tester.element(find.text('Not implemented yet')),
          )!.settings.arguments,
          allNumbers.first,
        );
        await back(tester);
        expect(records, findsOneWidget);
      });
    });

    testWidgets('Scrolling from a card opens nothing', (tester) async {
      await openRecords(tester);
      await tester.drag(
        find.byType(ReportListCard).at(1),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      expect(records, findsOneWidget);
    });
  });

  group('Content', () {
    /// Text of each card (Figma 5.2 / 5.10): category, status, title, a
    /// one-line excerpt, the numbers, date and reporter, files and action.
    const List<List<String>> cards = [
      [
        'Loan scam',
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
        'Someone opened a loan app account using my name…',
        'Someone opened a loan app account using my name and government ID.',
        'ITP-2026-0122 · INC-00122 · Nov 19, 2026 · Ana Reyes',
        '3 files · Priority: High',
        'Open record',
      ],
      [
        'Investment scam',
        'Verified',
        'Invited into a crypto group promising 30% weekly…',
        'Invited into a crypto group promising 30% weekly returns. Lost '
            '₱25,000.',
        'ITP-2026-0121 · INC-00121 · Nov 18, 2026 · Paolo Santos',
        '5 files',
        'Open record',
      ],
      [
        'Identity theft',
        'Resolved',
        'Account taken over after a fake login page.',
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
        'Online shopping scam',
        'Resolved',
        'Unreceived online order',
        'Paid for a pre-loved laptop that never arrived. The seller blocked '
            'me.',
        'ITP-2026-0097 · INC-00097 · Oct 21, 2026 · Gabrielle Lim',
        '2 files',
        'Open record',
      ],
    ];

    testWidgets('Cards show the text in order', (tester) async {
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
        // Dates use non-breaking spaces.
        expect([
          for (final text in texts) text.data!.replaceAll('\u00A0', ' '),
        ], cards[i]);
      }
    });

    testWidgets('First card is 10 below the search box', (tester) async {
      await openRecords(tester);
      expect(
        tester.getRect(find.byType(ReportListCard).first).top,
        tester.getRect(find.byType(ReportSearchField)).bottom + 10,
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
        [2, 1, 2, 5, 1, 1],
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
      expect(
        find.text('Reference number, Title, Reporting User, Category'),
        findsOneWidget,
      );
    });
  });

  group('Search', () {
    const Map<String, List<String>> searches = {
      'INC-00115': ['INC-00115'],
      'inc-00097': ['INC-00097'],
      'ITP-2026-0131': ['INC-00131'],
      'itp-2026-0112': ['INC-00112'],
      'taken over': ['INC-00115'],
      'UNRECEIVED': ['INC-00097'],
      '  fake loan  ': ['INC-00131'],
      'loan app account': ['INC-00122'],
      'crypto group': ['INC-00121'],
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
    testWidgets('Cards are at least 48 tall and fill the margins', (
      tester,
    ) async {
      await openRecords(tester);
      for (int i = 0; i < allNumbers.length; i++) {
        final Rect card = tester.getRect(find.byType(ReportListCard).at(i));
        expect(card.height, greaterThanOrEqualTo(48));
        expect(card.left, 16);
        expect(card.right, 374);
      }
      expect(tester.getSize(searchField).height, greaterThanOrEqualTo(44));
    });

    testWidgets('Cards are 12.66 apart', (tester) async {
      await openRecords(tester);
      for (int i = 1; i < allNumbers.length; i++) {
        expect(
          tester.getRect(find.byType(ReportListCard).at(i)).top -
              tester.getRect(find.byType(ReportListCard).at(i - 1)).bottom,
          closeTo(ReportListCard.listGap, 0.01),
        );
      }
    });

    testWidgets('Usable with the keyboard open', (tester) async {
      await openRecords(tester, size: const Size(360, 640));
      await tester.tap(searchField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await search(tester, 'crypto');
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
      'large text 390x844': (Size(390, 844), 1.5),
      'large text 412x915': (Size(412, 915), 1.5),
      'large text 360x640': (Size(360, 640), 1.5),
      'large text 320x568': (Size(320, 568), 1.5),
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
