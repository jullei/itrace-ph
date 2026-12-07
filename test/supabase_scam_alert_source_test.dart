import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:itraceph/slot1_public_access/models/scam_alert.dart';
import 'package:itraceph/slot1_public_access/services/supabase_scam_alert_source.dart';

void main() {
  test('loads only the public scam-alert RPC response', () async {
    Uri? requestedUri;
    final SupabaseClient client = SupabaseClient(
      'https://example.supabase.co',
      'test-publishable-key',
      httpClient: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode([
            {
              'alert_id': 'alert-1',
              'reference_no': 'ITP-2026-0001',
              'category': 'Phishing / smishing',
              'status': 'verified',
              'title': 'Phishing warning',
              'summary': 'A generalized public-awareness summary.',
              'report_count': 4,
              'updated_at': '2026-12-07T12:00:00Z',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);

    final List<ScamAlert> alerts = await SupabaseScamAlertSource(
      client,
    ).loadAlerts();

    expect(requestedUri?.path, '/rest/v1/rpc/public_scam_alerts');
    expect(alerts, hasLength(1));
    expect(alerts.single.category, ScamAlertCategory.phishing);
    expect(alerts.single.status, ScamAlertStatus.verified);
    expect(alerts.single.reference, 'ITP-2026-0001');
    expect(alerts.single.title, 'Phishing warning');
    expect(alerts.single.reportCount, 4);
    expect(alerts.single.recency, 0);
  });
}
