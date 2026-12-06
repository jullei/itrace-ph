import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/utils/app_exception.dart';
import 'package:itraceph/slot5_incident_management/controllers/personnel_notifications_controller.dart';
import 'package:itraceph/slot5_incident_management/controllers/report_detail_controller.dart';
import 'package:itraceph/slot5_incident_management/controllers/verify_report_controller.dart';
import 'package:itraceph/slot5_incident_management/models/incident_report.dart';
import 'package:itraceph/slot5_incident_management/models/personnel_notification.dart';
import 'package:itraceph/slot5_incident_management/models/report_action_models.dart';
import 'package:itraceph/slot5_incident_management/models/report_details.dart';
import 'package:itraceph/slot5_incident_management/models/verification_check.dart';
import 'package:itraceph/slot5_incident_management/services/incident_report_source.dart';
import 'package:itraceph/slot5_incident_management/services/notification_source.dart';
import 'package:itraceph/slot5_incident_management/services/report_action_source.dart';
import 'package:itraceph/slot5_incident_management/views/reject_report_view.dart';
import 'package:itraceph/slot5_incident_management/views/request_information_view.dart';
import 'package:itraceph/slot5_incident_management/views/resolve_report_view.dart';

/// A live source whose answer the test controls.
class _FakeActions extends SampleReportActionSource {
  _FakeActions({this.fail});

  /// Completes the next action; null answers at once.
  Completer<void>? gate;
  AppException? fail;
  final List<String> calls = [];

  @override
  bool get isLive => true;

  Future<ActionOutcome> _run(String call, [ActionOutcome? answer]) async {
    calls.add(call);
    await gate?.future;
    if (fail != null) throw fail!;
    return answer ?? const ActionOutcome();
  }

  @override
  Future<ActionOutcome> startReview(String r) => _run('startReview');

  @override
  Future<ActionOutcome> firstScreening(String r, Set<VerificationCheck> c) =>
      _run('firstScreening ${c.length}');

  @override
  Future<ActionOutcome> requestInfo(String r, String m) => _run(
    'requestInfo $m',
    ActionOutcome(dueAt: DateTime.utc(2026, 12, 9, 4)),
  );

  @override
  Future<ActionOutcome> reject(String r, int id, String e) =>
      _run('reject $id $e');

  @override
  Future<ActionOutcome> resolve(String r, {String? outcomeMessage}) => _run(
    'resolve ${outcomeMessage ?? '-'}',
    ActionOutcome(
      outcomeMessage: outcomeMessage ?? ResolveReportView.standardMessage,
    ),
  );
}

class _Reports implements IncidentReportSource {
  _Reports(this.status);
  final ReportStatus status;

  IncidentReport get _r => IncidentReport(
    reference: 'ITP-1',
    status: status,
    title: 't',
    category: 'c',
    dateLabel: 'd',
    reporterName: 'n',
    description: 'x',
    fileCount: 0,
  );

  @override
  List<IncidentReport> get reports => [_r];
  @override
  IncidentReport? find(String reference) => _r;
  @override
  ReportDetails? findDetails(String reference) => null;
}

const ReportDetails _details = ReportDetails(
  reference: 'ITP-1',
  incidentTime: '',
  incidentPlace: '',
  reporterEmail: '',
  reporterPhone: '',
  reporterNote: '',
  evidenceLabels: [],
  evidenceFiles: [],
);

Widget _app(Widget home) => MaterialApp(home: home);

void main() {
  group('Request Information', () {
    testWidgets(
      'needs a message; shows success only after the server says so',
      (tester) async {
        final actions = _FakeActions()..gate = Completer<void>();
        await tester.pumpWidget(
          _app(RequestInformationView(reference: 'ITP-1', source: actions)),
        );

        await tester.tap(find.text('Send request'));
        await tester.pump();
        expect(find.text('Write what information you need.'), findsOneWidget);
        expect(actions.calls, isEmpty);

        await tester.enterText(find.byType(TextField), 'Send the receipt');
        await tester.tap(find.text('Send request'));
        await tester.pump();
        // In flight: loading text, and no success claim yet.
        expect(find.text('Sending…'), findsOneWidget);
        expect(find.text('Request recorded'), findsNothing);

        actions.gate!.complete();
        await tester.pumpAndSettle();
        expect(find.text('Request recorded'), findsOneWidget);
        expect(find.textContaining('until Dec 9, 2026'), findsOneWidget);
        expect(actions.calls, ['requestInfo Send the receipt']);
      },
    );

    testWidgets('shows the API message and no success on a refusal', (
      tester,
    ) async {
      final actions = _FakeActions(
        fail: const AppException(
          'Information can be requested only while the report is Under Review',
        ),
      );
      await tester.pumpWidget(
        _app(RequestInformationView(reference: 'ITP-1', source: actions)),
      );
      await tester.enterText(find.byType(TextField), 'Please');
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('only while the report is Under Review'),
        findsOneWidget,
      );
      expect(find.text('Request recorded'), findsNothing);
      expect(find.text('Send request'), findsOneWidget); // can try again
    });
  });

  group('Reject', () {
    testWidgets('needs a reason and an explanation', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 2400);
      addTearDown(tester.view.reset);
      final actions = _FakeActions();
      await tester.pumpWidget(
        _app(RejectReportView(reference: 'ITP-1', source: actions)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Duplicate report'), findsOneWidget);

      await tester.tap(find.text('Reject report').last);
      await tester.pump();
      expect(find.text('Choose a reason.'), findsOneWidget);

      await tester.tap(find.text('No supporting evidence'));
      await tester.pump();
      await tester.tap(find.text('Reject report').last);
      await tester.pump();
      expect(find.text('Explain the reason.'), findsOneWidget);
      expect(actions.calls, isEmpty);

      await tester.enterText(find.byType(TextField), 'No proof sent');
      await tester.tap(find.text('Reject report').last);
      await tester.pumpAndSettle();
      expect(actions.calls, ['reject 2 No proof sent']);
      expect(find.text('Report rejected'), findsOneWidget);
    });
  });

  group('Resolve', () {
    testWidgets('an empty outcome shows the standard message after success', (
      tester,
    ) async {
      final actions = _FakeActions()..gate = Completer<void>();
      await tester.pumpWidget(
        _app(ResolveReportView(reference: 'ITP-1', source: actions)),
      );
      await tester.tap(find.text('Resolve report').last);
      await tester.pump();
      expect(find.text('Resolving…'), findsOneWidget);
      expect(find.text('Report resolved'), findsNothing);
      actions.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Report resolved'), findsOneWidget);
      expect(
        find.textContaining(ResolveReportView.standardMessage),
        findsOneWidget,
      );
      expect(actions.calls, ['resolve -']);
    });

    testWidgets('a refusal (wrong status) shows the message, not success', (
      tester,
    ) async {
      final actions = _FakeActions(
        fail: const AppException('Only a Verified report can be resolved'),
      );
      await tester.pumpWidget(
        _app(ResolveReportView(reference: 'ITP-1', source: actions)),
      );
      await tester.tap(find.text('Resolve report').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Only a Verified report can be resolved'),
        findsOneWidget,
      );
      expect(find.text('Report resolved'), findsNothing);
    });
  });

  group('Report detail controller', () {
    Future<ReportDetailController> make(
      WidgetTester tester,
      ReportStatus s,
      ReportActionSource a,
    ) async {
      late NavigatorState nav;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              nav = Navigator.of(c);
              return const SizedBox();
            },
          ),
        ),
      );
      return ReportDetailController(
        nav,
        _details,
        source: _Reports(s),
        actions: a,
      );
    }

    testWidgets('offers the actions that fit each status', (tester) async {
      final a = _FakeActions();
      Future<List<ReportAction>> of(ReportStatus s) async =>
          (await make(tester, s, a)).availableActions;
      expect(await of(ReportStatus.submitted), [ReportAction.startReview]);
      expect(await of(ReportStatus.underReview), [
        ReportAction.verify,
        ReportAction.requestInformation,
        ReportAction.reject,
      ]);
      expect(await of(ReportStatus.needsMoreInformation), [
        ReportAction.reject,
      ]);
      expect(await of(ReportStatus.verified), [ReportAction.resolve]);
      expect(await of(ReportStatus.resolved), isEmpty);
      expect(await of(ReportStatus.rejected), isEmpty);
    });

    testWidgets('start review refused: error shown, still on the same report', (
      tester,
    ) async {
      final a = _FakeActions(
        fail: const AppException('Only a Submitted report can be started.'),
      );
      final c = await make(tester, ReportStatus.submitted, a);
      await c.startReview();
      expect(c.errorMessage, 'Only a Submitted report can be started.');
      expect(c.isLoading, isFalse);
    });
  });

  group('Verify controller (live)', () {
    testWidgets('success sheet only after the first screening was saved', (
      tester,
    ) async {
      late NavigatorState nav;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              nav = Navigator.of(c);
              return const SizedBox();
            },
          ),
        ),
      );
      final a = _FakeActions()..gate = Completer<void>();
      final c = VerifyReportController(
        nav,
        _details,
        source: _Reports(ReportStatus.underReview),
        actions: a,
      );
      for (final check in VerificationCheck.values) {
        c.toggle(check);
      }
      var shown = false;
      final run = c.verify(
        confirm: () async => true,
        showSuccess: () async {
          shown = true;
          return false;
        },
      );
      await tester.pump();
      expect(c.isLoading, isTrue);
      expect(shown, isFalse); // never before the server answered
      a.gate!.complete();
      await run;
      expect(shown, isTrue);
      expect(a.calls, ['firstScreening 5']);
    });

    testWidgets('a refusal keeps the checks and shows no success', (
      tester,
    ) async {
      late NavigatorState nav;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              nav = Navigator.of(c);
              return const SizedBox();
            },
          ),
        ),
      );
      final a = _FakeActions(
        fail: const AppException('Only a report Under Review can be screened'),
      );
      final c = VerifyReportController(
        nav,
        _details,
        source: _Reports(ReportStatus.submitted),
        actions: a,
      );
      for (final check in VerificationCheck.values) {
        c.toggle(check);
      }
      var shown = false;
      await c.verify(
        confirm: () async => true,
        showSuccess: () async {
          shown = true;
          return false;
        },
      );
      expect(shown, isFalse);
      expect(c.errorMessage, contains('Under Review'));
      expect(c.isComplete, isTrue);
    });
  });

  group('Notifications mark all read', () {
    testWidgets('calls the server first; marks nothing if it fails', (
      tester,
    ) async {
      late NavigatorState nav;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              nav = Navigator.of(c);
              return const SizedBox();
            },
          ),
        ),
      );
      final source = _ReadSource();
      final c = PersonnelNotificationsController(
        nav,
        source: source,
        reports: _Reports(ReportStatus.submitted),
      );
      expect(c.unreadCount, 1);

      source.fail = true;
      await c.markAllRead();
      expect(source.calls, 1);
      expect(c.unreadCount, 1);
      expect(c.errorMessage, isNotNull);

      source.fail = false;
      await c.markAllRead();
      expect(source.calls, 2);
      expect(c.unreadCount, 0);
      expect(c.errorMessage, isNull);
    });
  });
}

class _ReadSource implements NotificationSource, NotificationReadMarker {
  bool fail = false;
  int calls = 0;

  @override
  List<PersonnelNotification> get notifications => [
    PersonnelNotification(
      id: 'n',
      kind: NotificationKind.newReport,
      title: 't',
      message: 'm',
      receivedAt: DateTime(2026),
      reportReference: 'ITP-1',
      isUnread: true,
    ),
  ];

  @override
  Future<void> markAllRead() async {
    calls++;
    if (fail) throw const AppException('Cannot reach the server.');
  }
}
