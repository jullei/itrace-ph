import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/utils/app_exception.dart';
import 'package:itraceph/slot5_incident_management/models/verification_check.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot5_incident_management/services/dashboard_source.dart';
import 'package:itraceph/slot5_incident_management/services/incident_report_source.dart';
import 'package:itraceph/slot5_incident_management/services/notification_source.dart';
import 'package:itraceph/slot5_incident_management/services/report_action_source.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/refresh_gate.dart';

const String _id = '00000000-0000-0000-0000-0000000000b1';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// Records the requests and answers like the backend.
class _Fake {
  final List<http.Request> requests = [];

  MockClient client(http.Response Function(http.Request) answer) =>
      MockClient((request) async {
        requests.add(request);
        return answer(request);
      });
}

http.Response _backend(http.Request r) {
  switch ('${r.method} ${r.url.path}') {
    case 'GET /api/slot5/me':
      return _json({
        'officer': {'id': 'x', 'cityId': 14, 'name': 'J. Reyes'},
      });
    case 'GET /api/slot5/dashboard':
      return _json({
        'counts': {
          'submitted': '1',
          'under_review': '2',
          'needs_more_information': '0',
          'verified': '3',
          'resolved': '4',
          'rejected': '5',
        },
      });
    case 'GET /api/slot5/reports':
      return _json({
        'reports': [
          {
            'report_id': _id,
            'reference_no': 'ITP-2026-0003',
            'title': 'Instant loan',
            'status': 'under_review',
            'priority': null,
            'submitted_at': '2026-12-06T07:07:28.651Z',
            'category': 'Other (Specify)',
            'category_other_text': 'Fake courier fee',
            'description': 'Fee asked',
            'reporter_name': 'Mark Dizon',
            'file_count': 2,
          },
          {
            'report_id': 'other',
            'reference_no': 'ITP-2026-0009',
            'title': 'Draft-like',
            'status': 'withdrawn',
            'submitted_at': null,
          },
        ],
      });
    case 'GET /api/slot5/reports/$_id':
      return _json({
        'report': {
          'reference_no': 'ITP-2026-0003',
          'incident_at': '2026-11-12T01:30:00.000Z',
          'platform_other_text': 'Loan app',
          'city': 'Quezon City',
          'suspect_contact_number': '09181112222',
          'ewallet_provider': 'GCash',
          'suspect_name': 'Rico Santos',
          'suspect_link': 'https://example.com/seller',
          'amount_lost': '4800.00',
          'reporter_email': 'mark.dizon@example.com',
          'reporter_phone': '09171234567',
        },
        'evidence': [
          {
            'file_name': 'receipt.pdf',
            'file_type': 'PDF',
            'uploaded_at': '2026-12-06T07:07:28.651Z',
          },
        ],
      });
    case 'GET /api/slot5/notifications':
      return _json({
        'notifications': [
          {
            'notification_id': 'n1',
            'type': 'new_report',
            'title': 'New report submitted',
            'body': 'ITP-2026-0003 was filed in Quezon City.',
            'reference_no': 'ITP-2026-0003',
            'read_at': null,
            'created_at': '2026-12-06T07:07:28.651Z',
          },
        ],
      });
    default:
      return _json({'error': 'not_found'}, 404);
  }
}

void main() {
  late _Fake fake;

  setUp(() {
    fake = _Fake();
    Slot5Api.setToken('test-token');
    Slot5Api.client = fake.client(_backend);
  });

  group('ReportStatus', () {
    test('has the paper\'s six statuses in order', () {
      expect(ReportStatus.values.map((s) => s.label), [
        'Submitted',
        'Under Review',
        'Needs More Information',
        'Verified',
        'Resolved',
        'Rejected',
      ]);
    });

    test('maps backend values, and not drafts or withdrawn', () {
      expect(ReportStatus.fromApi('under_review'), ReportStatus.underReview);
      expect(ReportStatus.fromApi('draft'), isNull);
      expect(ReportStatus.fromApi('withdrawn'), isNull);
    });
  });

  group('Http sources', () {
    test('send the Bearer token', () async {
      await const HttpDashboardSource().refresh();
      expect(
        fake.requests.every(
          (r) => r.headers['Authorization'] == 'Bearer test-token',
        ),
        isTrue,
      );
    });

    test('dashboard: officer and counts in the paper\'s order', () async {
      const HttpDashboardSource source = HttpDashboardSource();
      await source.refresh();
      expect(source.officer.name, 'Officer J. Reyes');
      expect(source.officer.initials, 'JR');
      expect(source.statusCounts.map((c) => c.count), [1, 2, 0, 3, 4, 5]);
    });

    test('reports: list, details, hidden statuses and ids', () async {
      const HttpIncidentReportSource source = HttpIncidentReportSource();
      await source.refresh();
      expect(source.reports.map((r) => r.reference), ['ITP-2026-0003']);
      final report = source.find('ITP-2026-0003')!;
      expect(report.status, ReportStatus.underReview);
      expect(report.reporterName, 'Mark Dizon');
      expect(report.fileCount, 2);
      expect(report.dateLabel, 'Dec 6, 2026');
      final details = source.findDetails('ITP-2026-0003')!;
      expect(details.incidentPlace, 'Loan app, Quezon City');
      expect(report.category, 'Fake courier fee');
      expect(details.city, 'Quezon City');
      expect(details.platform, 'Loan app');
      expect(details.scammerContact, '09181112222');
      expect(details.ewallet, 'GCash');
      expect(details.suspectName, 'Rico Santos');
      expect(details.suspectLink, 'https://example.com/seller');
      expect(details.amountLost, '4,800');
      expect(details.incidentTime, 'Nov 12, 2026, 9:30 AM');
      expect(
        details.evidenceFiles.single.description,
        'PDF · Uploaded Dec 6, 2026',
      );
      expect(HttpIncidentReportSource.idFor('ITP-2026-0003'), _id);
    });

    test('notifications', () async {
      const HttpNotificationSource source = HttpNotificationSource();
      await source.refresh();
      final n = source.notifications.single;
      expect(n.reportReference, 'ITP-2026-0003');
      expect(n.isUnread, isTrue);
    });

    test('a server refusal becomes a safe message', () async {
      Slot5Api.client = fake.client(
        (_) => _json({'error': 'access_blocked'}, 403),
      );
      await expectLater(
        const HttpDashboardSource().refresh(),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('Access blocked'),
          ),
        ),
      );
    });

    test('no network gives a plain message', () async {
      Slot5Api.client = MockClient((_) async => throw Exception('socket'));
      await expectLater(
        const HttpDashboardSource().refresh(),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            startsWith('Cannot reach the server'),
          ),
        ),
      );
    });

    test('no token asks the officer to sign in', () async {
      Slot5Api.setToken(null);
      await expectLater(
        const HttpDashboardSource().refresh(),
        throwsA(isA<AppException>()),
      );
      expect(fake.requests, isEmpty);
    });
  });

  group('Http actions', () {
    test(
      'first screening sends the 5 checks; reject sends reason and text',
      () async {
        await const HttpIncidentReportSource().refresh();
        fake.requests.clear();
        Slot5Api.client = fake.client(
          (_) => _json({'status': 'under_review'}, 201),
        );

        const HttpReportActionSource actions = HttpReportActionSource();
        await actions.firstScreening(
          'ITP-2026-0003',
          VerificationCheck.values.toSet(),
        );
        expect(
          fake.requests.single.url.path,
          '/api/slot5/reports/$_id/first-screening',
        );
        expect(
          jsonDecode(fake.requests.single.body)['checks'].values,
          everyElement(true),
        );

        await actions.reject('ITP-2026-0003', 2, 'No proof');
        expect(jsonDecode(fake.requests.last.body), {
          'reason_id': 2,
          'explanation': 'No proof',
        });
      },
    );

    test('the database\'s refusal reaches the caller', () async {
      await const HttpIncidentReportSource().refresh();
      Slot5Api.client = fake.client(
        (_) => _json({
          'error': 'action_not_allowed',
          'message': 'Only a Verified report can be resolved',
        }, 409),
      );
      await expectLater(
        const HttpReportActionSource().resolve('ITP-2026-0003'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('Verified'),
          ),
        ),
      );
    });

    test('an unknown report is refused before any request', () async {
      await expectLater(
        const HttpReportActionSource().startReview('ITP-9999-0000'),
        throwsA(isA<AppException>()),
      );
    });
  });

  group('RefreshGate', () {
    testWidgets('shows the screen at once for sample sources', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RefreshGate(
            sources: const [dashboardSource],
            builder: (_) => const Text('ready'),
          ),
        ),
      );
      expect(find.text('ready'), findsOneWidget);
    });

    testWidgets('loading, then the screen; or an error with Try again', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RefreshGate(
            sources: const [HttpDashboardSource()],
            builder: (_) => const Text('ready'),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('ready'), findsOneWidget);

      Slot5Api.client = fake.client((_) => _json({}, 500));
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: RefreshGate(
            sources: const [HttpDashboardSource()],
            builder: (_) => const Text('ready'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      Slot5Api.client = fake.client(_backend);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('ready'), findsOneWidget);
    });
  });
}
