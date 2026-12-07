import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/shared/services/backend_session.dart';
import 'package:itraceph/shared/utils/app_exception.dart';
import 'package:itraceph/slot5_incident_management/services/api_client.dart';
import 'package:itraceph/slot6_access_control_connection_detection/controllers/evidence_access_controller.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/access_log_entry.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/access_permission.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/evidence_access.dart';
import 'package:itraceph/slot6_access_control_connection_detection/models/evidence_item.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/evidence_access_source.dart';
import 'package:itraceph/slot6_access_control_connection_detection/services/slot6_json.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

EvidenceAccess _access() => Slot6Json.evidenceAccess(
  reference: 'ITP-2026-0011',
  title: 'School supplies fake',
  files: {
    'files': [
      {
        'file_name': 'shot.png',
        'file_type': 'PNG',
        'file_size_bytes': 245000,
        'storage_key': 'u1/123.png',
      },
      {
        'file_name': 'receipt.pdf',
        'file_type': 'PDF',
        'file_size_bytes': 1200000,
        'storage_key': null,
      },
    ],
  },
  access: {
    'officers': [
      {'officer_id': 'o-1', 'name': 'J. Reyes', 'can_open': false},
      {'officer_id': 'o-2', 'name': 'M. Cruz', 'can_open': true},
    ],
  },
  log: {
    'entries': [
      {
        'kind': 'opened',
        'message': 'J. Reyes opened shot.png',
        'subtitle': 'Quezon City',
        'created_at': '2026-12-07T03:30:00.000Z',
      },
    ],
  },
);

class _FakeSource implements EvidenceAccessSource {
  _FakeSource({this.fail = false});
  final bool fail;
  final List<Map<String, bool>> saved = [];

  @override
  String get defaultReference => 'ITP-2026-0011';

  @override
  EvidenceAccess? find(String reference) => _access();

  @override
  Future<void> saveAccess(String ref, Map<String, bool> changes) async {
    if (fail) throw const AppException('Could not save.');
    saved.add(changes);
  }
}

void main() {
  test('Mapper builds files, fixed rows, officers and the log', () {
    final EvidenceAccess a = _access();
    expect(a.files.first.storageKey, 'u1/123.png');
    expect(a.files.first.kind, EvidenceKind.image);
    expect(a.files.last.kind, EvidenceKind.document);
    expect(a.files.last.storageKey, isNull);
    expect(a.permissions.map((p) => p.name), [
      'Reporter',
      'J. Reyes',
      'M. Cruz',
      'Admins',
    ]);
    expect(a.permissions[1].canOpen, isFalse);
    expect(a.permissions.first.isFixed, isTrue);
    expect(a.log.single.description, 'J. Reyes opened shot.png');
    expect(a.log.single.action, AccessAction.openedFile);
  });

  test('Saving for a report that is not loaded sends nothing', () async {
    BackendSession.start('test-token');
    addTearDown(BackendSession.end);
    final List<String> seen = [];
    Slot5Api.client = MockClient((r) async {
      seen.add('${r.method} ${r.url.path} ${r.body}');
      return _json({'saved': 1});
    });
    // Without a known report ID nothing is sent.
    await HttpEvidenceAccessSource().saveAccess('ITP-9999-0000', {'o-1': true});
    expect(seen, isEmpty);
  });

  testWidgets('Save sends only changed switches and then clears them', (
    tester,
  ) async {
    final GlobalKey<NavigatorState> key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: key, home: const SizedBox()),
    );
    final _FakeSource source = _FakeSource();
    final EvidenceAccessController controller = EvidenceAccessController(
      key.currentState!,
      source.find('x')!,
      source: source,
    );
    addTearDown(controller.dispose);
    final AccessPermission reyes = controller.access.permissions[1];

    expect(controller.hasChanges, isFalse);
    controller.toggle(reyes);
    expect(controller.hasChanges, isTrue);
    controller.toggle(reyes);
    expect(controller.hasChanges, isFalse);

    controller.toggle(reyes);
    expect(await controller.save(), isTrue);
    expect(source.saved.single, {'o-1': true});
    expect(controller.hasChanges, isFalse);
    expect(controller.canOpen(reyes), isTrue);
  });

  testWidgets('A failed save keeps the switch and reports the error', (
    tester,
  ) async {
    final GlobalKey<NavigatorState> key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: key, home: const SizedBox()),
    );
    final _FakeSource source = _FakeSource(fail: true);
    final EvidenceAccessController controller = EvidenceAccessController(
      key.currentState!,
      source.find('x')!,
      source: source,
    );
    addTearDown(controller.dispose);
    final AccessPermission reyes = controller.access.permissions[1];
    controller.toggle(reyes);

    String? error;
    expect(await controller.save(onError: (m) => error = m), isFalse);
    expect(error, 'Could not save.');
    expect(controller.hasChanges, isTrue);
    expect(controller.isSaving, isFalse);
  });
}
