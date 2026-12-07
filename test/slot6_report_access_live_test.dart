import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/shared/services/backend_session.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/evidence_item.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/report_access.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/reporter_view.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/report_access_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/slot6_json.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

const Map<String, dynamic> _full = {
  'scope': 'full',
  'report': {
    'reference_no': 'ITP-2026-0011',
    'title': 'School supplies fake',
    'status': 'verified',
    'description': 'Paid but nothing arrived.',
    'date': '2026-12-07T03:30:00.000Z',
    'account': '@fakeshop',
    'reporter_name': 'Paolo S.',
    'reporter_phone': '09171234567',
    'file_count': 2,
  },
  'evidence': [
    {'file_name': 'shot.png', 'file_type': 'PNG', 'storage_key': 'u1/1.png'},
    {'file_name': 'receipt.pdf', 'file_type': 'PDF', 'storage_key': null},
  ],
};

const Map<String, dynamic> _limited = {
  'scope': 'limited',
  'report': {
    'reference_no': 'ITP-2026-0007',
    'title': 'Online shopping scam',
    'status': 'verified',
    'description': 'Seller vanished.',
    'date': '2026-12-01',
    'account': '@vanish',
    'file_count': 3,
  },
  'evidence': [],
};

void main() {
  test('Own-city report shows the reporter and the evidence files', () {
    final ReportAccess r = Slot6Json.reportAccess(_full)!;
    expect(r.status, ReportStatus.verified);
    expect(r.isAnonymous, isFalse);
    final VisibleReporter reporter = r.reporter as VisibleReporter;
    expect(reporter.name, 'Paolo S.');
    expect(r.evidence.first.storageKey, 'u1/1.png');
    expect(r.evidence.first.kind, EvidenceKind.image);
    expect(r.evidence.last.kind, EvidenceKind.document);
    expect(r.evidence.last.storageKey, isNull);
    expect(r.filesLabel, '2 files');
  });

  test('Another city\'s report hides the reporter', () {
    final ReportAccess r = Slot6Json.reportAccess(_limited)!;
    expect(r.isAnonymous, isTrue);
    expect(r.evidence, isEmpty);
    expect(r.filesLabel, '3 files');
  });

  test('A report with an unknown status is not shown', () {
    final Map<String, dynamic> bad = {
      'scope': 'full',
      'report': {'reference_no': 'ITP-2026-0001', 'status': 'draft'},
    };
    expect(Slot6Json.reportAccess(bad), isNull);
  });

  test('The source loads the report by reference and finds only that one', () async {
    BackendSession.start('test-token');
    addTearDown(BackendSession.end);
    final List<String> paths = [];
    Slot5Api.client = MockClient((r) async {
      paths.add('${r.method} ${r.url.path}');
      return _json(_full);
    });
    final HttpReportAccessSource source = HttpReportAccessSource()
      ..reference = 'ITP-2026-0011';
    await source.refresh();
    expect(paths, ['GET /api/slot6/reports/ITP-2026-0011/view']);
    expect(source.find('ITP-2026-0011'), isNotNull);
    expect(source.find('ITP-2026-0007'), isNull);
  });

  test('With no reference nothing is loaded', () async {
    int calls = 0;
    Slot5Api.client = MockClient((_) async {
      calls++;
      return _json(_full);
    });
    final HttpReportAccessSource source = HttpReportAccessSource();
    await source.refresh();
    expect(calls, 0);
  });
}
