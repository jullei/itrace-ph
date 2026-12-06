import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:itraceph/shared/services/backend_session.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';
import 'package:itraceph/slot1_public_access/services/supabase_account_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A fake Supabase project: answers like the Auth (/auth/v1) and database
/// (/rest/v1/rpc) APIs, and records what the app asked.
class FakeSupabase {
  final List<String> calls = [];

  /// Database functions: name to JSON answer.
  final Map<String, Object> rpc = {};

  /// Auth endpoints ("token", "signup", "resend", "verify", "recover",
  /// "user", "logout") to (status, body).
  final Map<String, (int, Object)> auth = {};

  bool offline = false;

  /// The server takes the request and never answers.
  bool hangs = false;

  late final SupabaseAccountService service = SupabaseAccountService(
    SupabaseClient(
      'https://project.supabase.co',
      'public-anon-key',
      httpClient: MockClient(_answer),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    ),
    timeout: const Duration(milliseconds: 300),
  );

  Future<http.Response> _answer(http.Request request) async {
    if (offline) throw http.ClientException('No internet');
    if (hangs) return Completer<http.Response>().future;
    final String path = request.url.path;
    calls.add('${request.method} $path');
    if (path.startsWith('/rest/v1/rpc/')) {
      final String name = path.substring('/rest/v1/rpc/'.length);
      final Object? body = rpc[name];
      if (body == null) return _json(request, 404, {'message': 'not found'});
      return _json(request, 200, body);
    }
    final String endpoint = path.split('/').last;
    final (int, Object)? answer = auth[endpoint];
    if (answer == null) return _json(request, 204, {});
    return _json(request, answer.$1, answer.$2);
  }

  /// A JSON answer to [request]. A real response always names its request,
  /// and the database client reads it, so the fake must too.
  static http.Response _json(
    http.Request request,
    int status,
    Object body,
  ) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
    request: request,
  );
}

String _jwt(String userId) {
  String part(Map<String, Object> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final int expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 900;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': userId, 'role': 'authenticated', 'exp': expires})}.'
      'signature';
}

Map<String, Object> _session(String email) {
  const String id = '00000000-0000-0000-0000-000000000101';
  return {
    'access_token': _jwt(id),
    'token_type': 'bearer',
    'expires_in': 900,
    'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 900,
    'refresh_token': 'refresh-token',
    'user': {
      'id': id,
      'aud': 'authenticated',
      'role': 'authenticated',
      'email': email,
      'app_metadata': {'provider': 'email'},
      'user_metadata': <String, Object>{},
      'created_at': '2026-12-06T00:00:00Z',
    },
  };
}

Map<String, Object> _authError(String code, String message) => {
  'code': 400,
  'error_code': code,
  'msg': message,
};

final RegistrationDetails _details = RegistrationDetails(
  firstName: 'Ana',
  surname: 'Cruz',
  birthdate: DateTime(1998, 3, 14),
  sex: 'Female',
  email: ' Ana.Cruz@example.com ',
  contactNumber: '09170000000',
  city: 'Makati City',
  password: 'Sample#2026',
);

void main() {
  late FakeSupabase server;

  setUp(() {
    server = FakeSupabase();
    server.rpc['account_sign_in_check'] = {'status': 'ok'};
  });

  group('Log in', () {
    test('a correct password gives the role from the database', () async {
      server.auth['token'] = (200, _session('ana.cruz@example.com'));
      server.rpc['account_record_sign_in'] = {
        'status': 'ok',
        'role': 'authorized_officer',
        'name': 'Carla Navarro',
        'email': 'c.navarro@itraceph.gov.ph',
        'city': 'Quezon City',
      };
      server.rpc['account_open_backend_session'] = {'token': 'backend-1'};

      final LogInResult result = await server.service.logIn(
        ' Ana.Cruz@example.com',
        'Sample#2026',
      );

      expect(result, isA<LogInSucceeded>());
      expect((result as LogInSucceeded).role, AccountRole.authorizedOfficer);
      // Who signed in, as the account holds them.
      expect(result.profile?.name, 'Carla Navarro');
      expect(result.profile?.initials, 'CN');
      expect(result.profile?.email, 'c.navarro@itraceph.gov.ph');
      expect(result.profile?.city, 'Quezon City');
      expect(server.calls, [
        'POST /rest/v1/rpc/account_sign_in_check',
        'POST /auth/v1/token',
        'POST /rest/v1/rpc/account_record_sign_in',
        'POST /rest/v1/rpc/account_open_backend_session',
      ]);
      // The backend API (backend/) gets the session token.
      expect(BackendSession.token, 'backend-1');
    });

    test('Log out ends the backend session, then the log in', () async {
      server.auth['token'] = (200, _session('ana.cruz@example.com'));
      server.rpc['account_record_sign_in'] = {
        'status': 'ok',
        'role': 'authorized_officer',
      };
      server.rpc['account_open_backend_session'] = {'token': 'backend-2'};
      server.rpc['account_close_backend_session'] = <String, Object>{};
      await server.service.logIn('ana.cruz@example.com', 'Sample#2026');
      expect(BackendSession.token, 'backend-2');

      await server.service.logOut();
      expect(BackendSession.token, isNull);
      expect(server.calls.skip(server.calls.length - 2).toList(), [
        'POST /rest/v1/rpc/account_close_backend_session',
        'POST /auth/v1/logout',
      ]);
    });

    test('without a backend session the log in fails and signs out', () async {
      server.auth['token'] = (200, _session('ana.cruz@example.com'));
      server.rpc['account_record_sign_in'] = {
        'status': 'ok',
        'role': 'authorized_officer',
      };
      // account_open_backend_session is not answered.
      await expectLater(
        server.service.logIn('ana.cruz@example.com', 'Sample#2026'),
        throwsA(isA<AccountServiceFailure>()),
      );
      expect(server.calls.last, 'POST /auth/v1/logout');
    });

    test('a locked account is refused before the password is sent', () async {
      server.rpc['account_sign_in_check'] = {
        'status': 'locked',
        'locked_until': '2026-12-06T10:15:00+00:00',
        'seconds': 900,
      };

      final LogInResult result = await server.service.logIn('a@b.co', 'x');

      expect(result, isA<LogInLocked>());
      expect(
        (result as LogInLocked).until,
        DateTime.utc(2026, 12, 6, 10, 15).toLocal(),
      );
      expect(server.calls, ['POST /rest/v1/rpc/account_sign_in_check']);
    });

    test('a wrong password is recorded and says the attempts left', () async {
      server.auth['token'] = (
        400,
        _authError('invalid_credentials', 'Invalid login credentials'),
      );
      server.rpc['account_record_failed_sign_in'] = {
        'status': 'incorrect',
        'attempts_left': 1,
      };

      final LogInResult result = await server.service.logIn('a@b.co', 'x');

      expect(result, isA<LogInIncorrect>());
      expect((result as LogInIncorrect).attemptsLeft, 1);
      expect(server.calls.last, 'POST /rest/v1/rpc/account_record_failed_sign_in');
    });

    test('the third wrong password opens the lockout', () async {
      server.auth['token'] = (
        400,
        _authError('invalid_credentials', 'Invalid login credentials'),
      );
      server.rpc['account_record_failed_sign_in'] = {
        'status': 'locked',
        'locked_until': '2026-12-06T10:15:00+00:00',
      };

      expect(await server.service.logIn('a@b.co', 'x'), isA<LogInLocked>());
    });

    test('a suspended account is signed out again', () async {
      server.auth['token'] = (200, _session('r.tan@example.com'));
      server.rpc['account_record_sign_in'] = {'status': 'suspended'};

      expect(
        await server.service.logIn('r.tan@example.com', 'Sample#2026'),
        isA<LogInSuspended>(),
      );
      expect(server.calls.last, 'POST /auth/v1/logout');
    });

    test('no connection is reported and nothing is counted', () async {
      server.offline = true;
      await expectLater(
        server.service.logIn('a@b.co', 'x'),
        throwsA(isA<AccountServiceOffline>()),
      );
    });

    test('a server that never answers gives up instead of spinning', () async {
      server.hangs = true;
      await expectLater(
        server.service.logIn('a@b.co', 'x'),
        throwsA(isA<AccountServiceOffline>()),
      );
    });

    test('too many requests is reported, not counted as a wrong password',
        () async {
      server.auth['token'] = (
        429,
        {
          'code': 429,
          'error_code': 'over_request_rate_limit',
          'msg': 'Request rate limit reached',
        },
      );
      await expectLater(
        server.service.logIn('a@b.co', 'x'),
        throwsA(isA<AccountServiceFailure>()),
      );
      expect(
        server.calls,
        isNot(contains('POST /rest/v1/rpc/account_record_failed_sign_in')),
      );
    });
  });

  group('Create account', () {
    test('the email status comes from the database', () async {
      server.rpc['account_email_status'] = {
        'status': 'restricted',
        'reason': 'Confirmed platform misuse',
      };
      final EmailStatus status = await server.service.emailStatus('x@y.co');
      expect(status, isA<EmailRestricted>());
      expect((status as EmailRestricted).reason, 'Confirmed platform misuse');

      server.rpc['account_email_status'] = {'status': 'registered'};
      expect(
        await server.service.emailStatus('x@y.co'),
        isA<EmailRegistered>(),
      );
      server.rpc['account_email_status'] = {'status': 'available'};
      expect(
        await server.service.emailStatus('x@y.co'),
        isA<EmailAvailable>(),
      );
    });

    test('sign-up sends the form, and Resend asks for a new code', () async {
      server.auth['signup'] = (200, _session('ana.cruz@example.com')['user']!);
      expect(
        await server.service.sendRegistrationCode(_details),
        isA<CodeSent>(),
      );
      expect(server.calls.last, 'POST /auth/v1/signup');

      expect(
        await server.service.sendRegistrationCode(_details, resend: true),
        isA<CodeSent>(),
      );
      expect(server.calls.last, 'POST /auth/v1/resend');
    });

    test('the server\'s one-minute wait becomes a countdown', () async {
      server.auth['resend'] = (
        429,
        {
          'code': 429,
          'error_code': 'over_email_send_rate_limit',
          'msg': 'For security purposes, you can only request this after 42 '
              'seconds.',
        },
      );
      final CodeRequest answer = await server.service.sendRegistrationCode(
        _details,
        resend: true,
      );
      expect(answer, isA<CodeTooSoon>());
      expect((answer as CodeTooSoon).seconds, 42);
    });

    test('a server error is reported as a problem, not as no connection', () async {
      // For example the database refusing the form: Supabase answers 500.
      server.auth['signup'] = (
        500,
        {
          'code': 500,
          'error_code': 'unexpected_failure',
          'msg': 'Database error saving new user',
        },
      );
      await expectLater(
        server.service.sendRegistrationCode(_details),
        throwsA(isA<AccountServiceFailure>()),
      );
    });

    test('SMS codes are not offered on this backend', () async {
      expect(server.service.canSendSms, isFalse);
      await expectLater(
        server.service.sendRegistrationCode(
          _details,
          channel: CodeChannel.sms,
        ),
        throwsA(isA<AccountServiceFailure>()),
      );
    });

    test('a right code creates the account and signs out again', () async {
      server.auth['verify'] = (200, _session('ana.cruz@example.com'));
      expect(
        await server.service.verifyRegistrationCode(_details, '123456'),
        isTrue,
      );
      expect(server.calls, ['POST /auth/v1/verify', 'POST /auth/v1/logout']);
    });

    test('a wrong or expired code is refused', () async {
      server.auth['verify'] = (
        403,
        _authError('otp_expired', 'Token has expired or is invalid'),
      );
      expect(
        await server.service.verifyRegistrationCode(_details, '000000'),
        isFalse,
      );
    });
  });

  group('Forgot password', () {
    test('a reset code, then the new password, then sign out', () async {
      expect(
        await server.service.sendPasswordResetCode('ana.cruz@example.com'),
        isA<CodeSent>(),
      );
      server.auth['verify'] = (200, _session('ana.cruz@example.com'));
      expect(
        await server.service.verifyPasswordResetCode(
          'ana.cruz@example.com',
          '123456',
        ),
        isTrue,
      );
      server.auth['user'] = (200, _session('ana.cruz@example.com')['user']!);
      await server.service.updatePassword('ana.cruz@example.com', 'New#2026a');
      expect(server.calls, [
        'POST /auth/v1/recover',
        'POST /auth/v1/verify',
        'PUT /auth/v1/user',
        'POST /auth/v1/logout',
      ]);
    });

    test('a password the server finds too weak gets the criteria message', () async {
      server.auth['verify'] = (200, _session('ana.cruz@example.com'));
      await server.service.verifyPasswordResetCode('a@b.co', '123456');
      server.auth['user'] = (
        422,
        {
          'code': 422,
          'error_code': 'weak_password',
          'msg': 'Password should contain at least one character of each kind.',
          'weak_password': {
            'reasons': ['characters'],
          },
        },
      );
      await expectLater(
        server.service.updatePassword('a@b.co', 'sample#2026'),
        throwsA(
          isA<AccountServiceFailure>().having(
            (failure) => failure.message,
            'message',
            contains('criteria'),
          ),
        ),
      );
    });

    test('the same password as before is refused with a message', () async {
      server.auth['verify'] = (200, _session('ana.cruz@example.com'));
      await server.service.verifyPasswordResetCode('a@b.co', '123456');
      server.auth['user'] = (
        422,
        {
          'code': 422,
          'error_code': 'same_password',
          'msg': 'New password should be different from the old password.',
        },
      );
      await expectLater(
        server.service.updatePassword('a@b.co', 'Sample#2026'),
        throwsA(
          isA<AccountServiceFailure>().having(
            (failure) => failure.message,
            'message',
            contains('different'),
          ),
        ),
      );
    });
  });
}
