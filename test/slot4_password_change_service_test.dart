import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/supabase_password_change_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Change Password sends its code itself, so the email can use the Change
/// Password design. These tests check what it asks Supabase Auth and how it
/// reads the answers.
void main() {
  late List<http.Request> requests;
  late (int, Object)? answer;
  late bool offline;

  SupabasePasswordChangeService service() => SupabasePasswordChangeService(
    SupabaseClient(
      'https://project.supabase.co',
      'public-anon-key',
      httpClient: MockClient((http.Request request) async {
        if (offline) throw http.ClientException('No internet');
        requests.add(request);
        final (int, Object) reply = answer ?? (200, {});
        return http.Response(
          jsonEncode(reply.$2),
          reply.$1,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    ),
    timeout: const Duration(milliseconds: 300),
  );

  setUp(() {
    requests = [];
    answer = null;
    offline = false;
  });

  test('sends the code with the Change Password marker', () async {
    final CodeRequest sent = await service().sendCode(' Ana.Cruz@Example.com ');

    expect(sent, isA<CodeSent>());
    expect(requests, hasLength(1));
    final http.Request request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/auth/v1/recover');
    expect(
      request.url.queryParameters['redirect_to'],
      'itraceph://change-password',
    );
    expect(
      (jsonDecode(request.body) as Map<String, dynamic>)['email'],
      'ana.cruz@example.com',
    );
  });

  test('the one-minute wait becomes a countdown', () async {
    answer = (
      429,
      {
        'code': 429,
        'error_code': 'over_email_send_rate_limit',
        'msg': 'For security purposes, you can only request this after 42 '
            'seconds.',
      },
    );

    final CodeRequest sent = await service().sendCode('ana.cruz@example.com');

    expect(sent, isA<CodeTooSoon>());
    expect((sent as CodeTooSoon).seconds, 42);
  });

  test('too many requests without a wait is a failure message', () async {
    answer = (
      429,
      {'code': 429, 'error_code': 'over_request_rate_limit', 'msg': 'Slow down'},
    );

    await expectLater(
      service().sendCode('ana.cruz@example.com'),
      throwsA(isA<AccountServiceFailure>()),
    );
  });

  test('no connection is reported as offline', () async {
    offline = true;

    await expectLater(
      service().sendCode('ana.cruz@example.com'),
      throwsA(isA<AccountServiceOffline>()),
    );
  });
}
