import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot5_incident_management/models/session_personnel_access.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot5_incident_management/services/incident_record_source.dart';
import 'package:itraceph/slot5_incident_management/services/slot5_json.dart';

const String _id = '00000000-0000-0000-0000-0000000000b1';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// Records the requests and answers like the backend.
http.Response _backend(http.Request r) {
  switch ('${r.method} ${r.url.path}') {
    case 'GET /api/slot6/incident-records':
      return _json({
        'filter': 'all',
        'records': [
          {
            'incident_no': 'INC-00003',
            'reference_no': 'ITP-2026-0003',
            'category': 'Loan scam',
            'title': 'Instant loan',
            'status': 'verified',
            'reporter_name': 'Mark Dizon',
            'evidence_count': 2,
            'recorded_at': '2026-12-06T07:07:28.651Z',
            'description': 'Fee asked',
          },
          {
            // Its report is not in the Reports list: no timeline.
            'incident_no': 'INC-00004',
            'reference_no': 'ITP-2026-0999',
            'category': 'Phishing',
            'title': 'Fake bank text',
            'status': 'resolved',
            'reporter_name': 'Ana Cruz',
            'evidence_count': 0,
            'recorded_at': '2026-12-05T01:00:00.000Z',
            'description': 'A text asked for a code',
          },
          {
            'incident_no': 'INC-00005',
            'reference_no': 'ITP-2026-0005',
            'category': 'Phishing',
            'title': 'Hidden status',
            'status': 'withdrawn',
          },
          {
            'incident_no': '',
            'reference_no': 'ITP-2026-0006',
            'category': 'Phishing',
            'title': 'No incident number',
            'status': 'verified',
          },
        ],
      });
    case 'GET /api/slot5/reports':
      return _json({
        'reports': [
          {
            'report_id': _id,
            'reference_no': 'ITP-2026-0003',
            'title': 'Instant loan',
            'status': 'verified',
            'submitted_at': '2026-12-06T07:07:28.651Z',
            'category': 'Loan scam',
            'description': 'Fee asked',
            'reporter_name': 'Mark Dizon',
            'file_count': 2,
          },
        ],
      });
    case 'GET /api/slot5/reports/$_id':
      return _json({
        'report': {'reference_no': 'ITP-2026-0003', 'city': 'Quezon City'},
        'evidence': [],
      });
    case 'GET /api/slot5/reports/$_id/history':
      // The backend lists the oldest first.
      return _json({
        'events': [
          {
            'event_id': 1,
            'event_type': 'status_change',
            'status_after': 'submitted',
            'message': 'Report submitted',
            'created_at': '2026-12-06T07:07:28.651Z',
          },
          {
            'event_id': 2,
            'event_type': 'note_added',
            'status_after': null,
            'message': 'Verified by the officer',
            'created_at': '2026-12-07T02:25:00.000Z',
          },
        ],
      });
    default:
      return _json({'error': 'not_found'}, 404);
  }
}

void main() {
  final List<http.Request> requests = [];

  setUp(() {
    requests.clear();
    Slot5Api.setToken('test-token');
    Slot5Api.client = MockClient((request) async {
      requests.add(request);
      return _backend(request);
    });
  });

  group('Incident Records (live)', () {
    test('lists the city records from the Slot 6 route, with the token', () async {
      const HttpIncidentRecordSource source = HttpIncidentRecordSource();
      await source.refresh();

      expect(
        requests.any((r) => r.url.path == '/api/slot6/incident-records'),
        isTrue,
      );
      expect(
        requests.every((r) => r.headers['Authorization'] == 'Bearer test-token'),
        isTrue,
      );
      // The withdrawn row and the row without an INC- number are left out.
      expect(source.records.map((r) => r.incidentNumber), [
        'INC-00003',
        'INC-00004',
      ]);
      final record = source.find('INC-00003')!;
      expect(record.report.reference, 'ITP-2026-0003');
      expect(record.report.status, ReportStatus.verified);
      expect(record.report.reporterName, 'Mark Dizon');
      expect(record.report.fileCount, 2);
      expect(record.report.dateLabel, 'Dec 6, 2026');
      expect(source.find('INC-99999'), isNull);
    });

    test('gives every record details that say nothing is assigned', () async {
      const HttpIncidentRecordSource source = HttpIncidentRecordSource();
      await source.refresh();

      final details = source.findDetails('INC-00003')!;
      expect(details.incidentNumber, 'INC-00003');
      expect(details.assigneeName, 'Not assigned yet');
      expect(details.assigneeUnit, isEmpty);
      expect(source.findDetails('INC-99999'), isNull);
    });

    test('loads each timeline newest first', () async {
      const HttpIncidentRecordSource source = HttpIncidentRecordSource();
      await source.refresh();

      final events = source.findEvents('INC-00003')!;
      expect(events.map((e) => e.title), ['Note added', 'Submitted']);
      expect(events.first.description, 'Verified by the officer');
      expect(events.first.dateLabel, 'Dec 7, 2026');
      expect(events.first.timeLabel, '10:25 AM');
      // A record whose report is unknown stays listed without a timeline.
      expect(source.find('INC-00004'), isNotNull);
      expect(source.findEvents('INC-00004'), isNull);
    });

    test('a failing list is reported, not swallowed', () async {
      Slot5Api.client = MockClient((_) async => _json({'error': 'x'}, 500));
      await expectLater(
        const HttpIncidentRecordSource().refresh(),
        throwsA(anything),
      );
    });
  });

  group('Slot5Json incident mappers', () {
    test('incidentRecord needs a known status and an INC- number', () {
      expect(
        Slot5Json.incidentRecord({'incident_no': 'INC-1', 'status': 'draft'}),
        isNull,
      );
      expect(
        Slot5Json.incidentRecord({'incident_no': '', 'status': 'verified'}),
        isNull,
      );
    });

    test('progressEvent titles from the status, else the event type', () {
      expect(
        Slot5Json.progressEvent({
          'status_after': 'resolved',
          'event_type': 'x',
        }).title,
        'Resolved',
      );
      expect(
        Slot5Json.progressEvent({'event_type': 'info_requested'}).title,
        'Info requested',
      );
      expect(Slot5Json.progressEvent({}).title, 'Update');
    });
  });

  group('Personnel Access (live)', () {
    test('shows the signed-in officer, not the sample officer', () {
      final access = sessionPersonnelAccess(
        'abc',
        const AccountProfile(
          name: 'J. Reyes',
          email: 'itraceph.support+jreyes@gmail.com',
          role: AccountRole.authorizedOfficer,
          city: 'Quezon City',
        ),
      );

      expect(access.account.name, 'J. Reyes');
      expect(access.account.initials, 'JR');
      expect(access.account.email, 'itraceph.support+jreyes@gmail.com');
      expect(access.account.city, 'Quezon City');
      expect(access.account.role.label, 'Authorized Officer');
      expect(access.permissions.length, 10);
      expect(
        access.permissions.first.label,
        'Review reports for Quezon City',
      );
      expect(access.permissions.where((p) => p.isAllowed).length, 6);
    });

    test('an officer with no city still gets readable text', () {
      final access = sessionPersonnelAccess(
        'abc',
        const AccountProfile(
          name: 'T. Mendoza',
          email: 't@example.com',
          role: AccountRole.authorizedOfficer,
        ),
      );
      expect(access.permissions.first.label, 'Review reports for your city');
    });
  });
}
