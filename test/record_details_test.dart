import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_router.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/widgets/personnel_bottom_nav.dart';
import 'package:itraceph/shared/widgets/personnel_top_bar.dart';
import 'package:itraceph/slot5_incident_management/controllers/record_details_controller.dart';
import 'package:itraceph/slot5_incident_management/models/incident_details.dart';
import 'package:itraceph/slot5_incident_management/models/incident_record.dart';
import 'package:itraceph/slot5_incident_management/models/progress_event.dart';
import 'package:itraceph/slot5_incident_management/models/sample_incident_records.dart';
import 'package:itraceph/slot5_incident_management/models/sample_personnel_data.dart';
import 'package:itraceph/slot5_incident_management/services/incident_record_source.dart';
import 'package:itraceph/slot5_incident_management/views/evidence_review_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_management_view.dart';
import 'package:itraceph/slot5_incident_management/views/incident_records_view.dart';
import 'package:itraceph/slot5_incident_management/views/record_details_view.dart';
import 'package:itraceph/slot5_incident_management/views/report_history_view.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/evidence_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/record_summary_card.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/reporter_card.dart';

final Finder screen = find.byType(RecordDetailsView);

/// The note under the title, as one sentence.
const String note =
    '${RecordDetailsView.noteTitle} ${RecordDetailsView.noteMessage}';

/// INC-00097, the Resolved sample record (the last card).
final IncidentRecord resolved = sampleIncidentRecords.last;

Finder inNav(String label) => find.descendant(
  of: find.byType(PersonnelBottomNav),
  matching: find.text(label),
);

Finder inTopBar(String text) => find.descendant(
  of: find.byType(PersonnelTopBar),
  matching: find.text(text),
);

void setScreen(WidgetTester tester, Size size, double textScale) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> openRoute(
  WidgetTester tester,
  RouteSettings settings, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  setScreen(tester, size, textScale);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      onGenerateInitialRoutes: (_) => [AppRouter.onGenerateRoute(settings)],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Opens a record the way a user does: Records, then its "Open record".
Future<void> openFromRecords(WidgetTester tester, int index) async {
  await openRoute(
    tester,
    const RouteSettings(name: AppRoutes.personnelDashboard),
  );
  await tapAndSettle(tester, inNav('Records'));
  await tapAndSettle(tester, find.text('Open record').at(index));
  expect(screen, findsOneWidget);
}

/// Shows [record] alone, for a record that is not in the sample list.
Future<void> pumpRecord(WidgetTester tester, IncidentRecord record) async {
  setScreen(tester, const Size(390, 844), 1);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: RecordDetailsView(record: record),
    ),
  );
  await tester.pumpAndSettle();
}

/// A record source that only has a history.
class _History implements IncidentRecordSource {
  const _History(this.events);

  final List<ProgressEvent>? events;

  @override
  List<IncidentRecord> get records => const [];

  @override
  IncidentRecord? find(String incidentNumber) => null;

  @override
  IncidentDetails? findDetails(String incidentNumber) => null;

  @override
  List<ProgressEvent>? findEvents(String incidentNumber) => events;
}

ProgressEvent event(String title, String date) => ProgressEvent(
  title: title,
  description: '',
  author: 'Authorized personnel',
  dateLabel: date,
  timeLabel: '9:00 AM',
);

void main() {
  group('Figma 5.20', () {
    testWidgets('Open record shows the record, read-only', (tester) async {
      await openFromRecords(tester, sampleIncidentRecords.length - 1);

      // The record number is the title, and it is in the card too.
      expect(inTopBar('INC-00097'), findsOneWidget);
      expect(find.text('INC-00097'), findsNWidgets(2));
      expect(find.text(note), findsOneWidget);
      for (final String text in [
        'Online shopping scam',
        'Resolved',
        'Unreceived online order',
        'Paid for a pre-loved laptop that never arrived. The seller blocked '
            'me.',
        'Report reference',
        'ITP-2026-0097',
        'Record number',
        'View Incident History',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        tester
            .widget<PersonnelBottomNav>(find.byType(PersonnelBottomNav))
            .selectedTab,
        PersonnelTab.records,
      );
    });

    testWidgets('It has no review actions and is not the earlier screen', (
      tester,
    ) async {
      await openFromRecords(tester, 1);
      expect(find.byType(IncidentManagementView), findsNothing);
      for (final String action in [
        'Resolve Incident',
        'Resolve Report',
        'Internal notes',
        'Monitor progress',
        'Save categorization',
        'Reassign',
        'Manage Access',
      ]) {
        expect(find.text(action), findsNothing, reason: action);
      }
    });

    testWidgets('Back returns to the records', (tester) async {
      await openFromRecords(tester, 0);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(IncidentRecordsView), findsOneWidget);
      expect(
        find.byType(RecordDetailsView, skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('View Incident History opens the history', (tester) async {
      await openFromRecords(tester, 0);
      await tapAndSettle(tester, find.text('View Incident History'));
      expect(find.byType(ReportHistoryView), findsOneWidget);
    });

    testWidgets('A missing or unknown number shows a safe placeholder', (
      tester,
    ) async {
      for (final Object? argument in [null, 42, 'INC-00000', 'ITP-2026-0097']) {
        await openRoute(
          tester,
          RouteSettings(name: AppRoutes.recordDetails, arguments: argument),
        );
        expect(tester.takeException(), isNull);
        expect(screen, findsNothing);
        expect(find.widgetWithText(AppBar, 'Record Details'), findsOneWidget);
      }
    });
  });

  group('With the report loaded', () {
    // ITP-2026-0124 has sample details, so its cards can be shown.
    final IncidentRecord record = IncidentRecord(
      incidentNumber: 'INC-00124',
      report: sampleReports
          .firstWhere((report) => report.reference == 'ITP-2026-0124')
          .withStatus(ReportStatus.verified),
    );

    testWidgets('The Reporting User and the evidence show, view only', (
      tester,
    ) async {
      await pumpRecord(tester, record);
      expect(find.byType(RecordSummaryCard), findsOneWidget);
      expect(find.byType(ReporterCard), findsOneWidget);
      expect(find.text('REPORTING USER'), findsOneWidget);
      expect(find.byType(EvidenceCard), findsOneWidget);
      expect(find.text('Review All'), findsOneWidget);
      // Read-only: evidence access is managed from Report Details.
      expect(find.text('Manage Access'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Review All opens Evidence Review', (tester) async {
      await pumpRecord(tester, record);
      await tapAndSettle(tester, find.text('Review All'));
      expect(find.byType(EvidenceReviewView), findsOneWidget);
    });
  });

  group('Status date', () {
    test('The card lists the numbers, then the status with its date', () {
      expect(RecordSummaryCard(record: resolved).rows, [
        ('Report reference', 'ITP-2026-0097'),
        ('Record number', 'INC-00097'),
      ]);
      expect(
        RecordSummaryCard(record: resolved, statusDate: 'Nov 28, 2026').rows,
        [
          ('Report reference', 'ITP-2026-0097'),
          ('Record number', 'INC-00097'),
          ('Resolved', 'Nov 28, 2026'),
        ],
      );
    });

    testWidgets('It is the day the history says the status was reached', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      String? dateOf(IncidentRecord record, IncidentRecordSource history) =>
          RecordDetailsController(
            navigator,
            record,
            records: history,
          ).statusDate;

      // Newest first, as the sources give it.
      final _History history = _History([
        event('Resolved', 'Nov 28, 2026'),
        event('Verified', 'Nov 20, 2026'),
        event('Under Review', 'Nov 19, 2026'),
      ]);
      final IncidentRecord verified = sampleIncidentRecords.first;
      expect(dateOf(resolved, history), 'Nov 28, 2026');
      expect(dateOf(verified, history), 'Nov 20, 2026');
      // No history, or none for this status: no date is made up.
      expect(dateOf(resolved, const _History(null)), isNull);
      expect(
        dateOf(resolved, _History([event('Verified', 'Nov 20, 2026')])),
        isNull,
      );
    });
  });

  group('Layout', () {
    const Map<String, (Size, double)> screens = {
      '390x844': (Size(390, 844), 1),
      '320x568': (Size(320, 568), 1),
      'large text 320x568': (Size(320, 568), 2),
      'landscape': (Size(844, 390), 1),
      'wide window': (Size(1280, 800), 1),
    };

    screens.forEach((name, layout) {
      testWidgets('No overflow: $name', (tester) async {
        await openRoute(
          tester,
          const RouteSettings(
            name: AppRoutes.recordDetails,
            arguments: 'INC-00097',
          ),
          size: layout.$1,
          textScale: layout.$2,
        );
        expect(screen, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
