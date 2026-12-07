import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/shared/services/backend_session.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot5_incident_management/views/widgets/action_button.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/add_report_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/addable_report.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/add_report_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/views/add_report_view.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

const Map<String, dynamic> _eligible = {
  'reports': [
    {
      'reference_no': 'ITP-2026-0011',
      'status': 'verified',
      'city': 'Quezon City',
      'incident_at': '2026-12-07T03:30:00.000Z',
      'title': 'School supplies fake',
      'limited': false,
      'state': 'add',
    },
    {
      'reference_no': 'ITP-2026-0012',
      'status': 'verified',
      'city': 'Quezon City',
      'incident_at': '2026-12-06T03:30:00.000Z',
      'title': 'Already here',
      'limited': false,
      'state': 'in_case',
    },
    {
      'reference_no': 'ITP-2026-0007',
      'status': 'verified',
      'city': 'Makati',
      'incident_at': '2026-12-01T03:30:00.000Z',
      'title': null,
      'limited': true,
      'state': 'unavailable',
    },
    {
      'reference_no': 'ITP-2026-0003',
      'status': 'verified',
      'city': 'Quezon City',
      'incident_at': '2026-11-20T03:30:00.000Z',
      'title': 'In another case',
      'limited': false,
      'state': 'unavailable',
      'case_no': 'CASE-009',
    },
  ],
};

const Map<String, dynamic> _updatedCase = {
  'case_no': 'CASE-021',
  'title': 'Fake seller',
  'status': 'Under Review',
  'assignees': ['J. Reyes'],
  'reports': [
    {
      'reference_no': 'ITP-2026-0011',
      'category': 'Online shopping scam',
      'incident_at': '2026-12-07T03:30:00.000Z',
      'city': 'Quezon City',
      'is_original': false,
      'title': 'School supplies fake',
      'reporter': 'Ana Cruz',
    },
  ],
  'shared': {'contact_number': '09651568931', 'suspect_name': null},
  'added': 'ITP-2026-0011',
};

void main() {
  setUp(() => BackendSession.start('test-token'));
  tearDown(BackendSession.end);

  test('Search reads each row\'s state and the reason it cannot be added', () async {
    String? query;
    Slot5Api.client = MockClient((r) async {
      expect(r.url.path, '/api/slot6/cases/CASE-021/eligible');
      query = r.url.queryParameters['q'];
      return _json(_eligible);
    });
    final List<AddableReport> rows = await const AddReportSource().search(
      'CASE-021',
      ' 0011 ',
    );
    expect(query, '0011');
    expect(rows.map((r) => r.state), [
      AddableState.add,
      AddableState.inCase,
      AddableState.unavailable,
      AddableState.unavailable,
    ]);
    expect(rows[0].reason, isNull);
    expect(rows[1].reason, 'Already in this case');
    expect(rows[2].reason, 'Handled by Makati');
    expect(rows[2].title, isNull);
    expect(rows[3].reason, 'Already in CASE-009');
  });

  test('Add posts the reference and returns the updated case', () async {
    String? body;
    Slot5Api.client = MockClient((r) async {
      expect('${r.method} ${r.url.path}', 'POST /api/slot6/cases/CASE-021/reports');
      body = r.body;
      return _json(_updatedCase, 201);
    });
    final updated = await const AddReportSource().add(
      'CASE-021',
      'ITP-2026-0011',
    );
    expect(jsonDecode(body!), {'reference_no': 'ITP-2026-0011'});
    expect(updated.caseNumber, 'CASE-021');
    expect(updated.reportCount, 1);
  });

  test('A refused add shows the server message and keeps the list', () async {
    Slot5Api.client = MockClient((r) async {
      if (r.method == 'POST') {
        return _json({
          'error': 'action_not_allowed',
          'message': 'ITP-2026-0011 is already in CASE-009.',
        }, 409);
      }
      return _json(_eligible);
    });
    final AddReportController controller = AddReportController('CASE-021');
    addTearDown(controller.dispose);
    await controller.search('');
    expect(controller.reports, hasLength(4));

    expect(await controller.add('ITP-2026-0011'), isNull);
    expect(controller.error, contains('already in CASE-009'));
    expect(controller.adding, isNull);
    expect(controller.reports, hasLength(4));
  });

  testWidgets('Only a report that can be added has an active button', (
    tester,
  ) async {
    Slot5Api.client = MockClient((_) async => _json(_eligible));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AddReportView(caseNumber: 'CASE-021'),
      ),
    );
    await tester.pumpAndSettle();

    final Finder add = find.widgetWithText(ActionButton, 'Add to case');
    expect(add, findsOneWidget);
    expect(tester.widget<ActionButton>(add).onTap, isNotNull);
    for (final String reason in [
      'Already in this case',
      'Handled by Makati',
      'Already in CASE-009',
    ]) {
      final Finder row = find.widgetWithText(ActionButton, reason);
      expect(row, findsOneWidget);
      expect(tester.widget<ActionButton>(row).onTap, isNull);
    }
    // Another city's title is not shown.
    expect(find.textContaining('Details limited'), findsOneWidget);
  });
}
