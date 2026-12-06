import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../shared/services/backend_session.dart';

import '../models/account.dart';
import 'account_service.dart';

/// Accounts on the real backend (Supabase).
///
/// Supabase Auth keeps passwords and sends the email codes; the database
/// functions in supabase/migrations apply the Final Paper's rules (lockout,
/// suspension, restricted emails). See supabase/README.md.
class SupabaseAccountService implements AccountService {
  SupabaseAccountService(
    this._client, {
    this._timeout = const Duration(seconds: 15),
  });

  final SupabaseClient _client;

  /// The backend API's session token from the last log in, ended at Log out.
  String? _backendToken;

  /// How long one call to Supabase may take before the app says it cannot
  /// connect, instead of spinning for as long as the phone keeps trying.
  final Duration _timeout;

  static const String _serverError =
      'Something went wrong on our side. Please try again.';
  static const String _tooMany =
      'Too many requests. Wait a moment and try again.';
  static const String _weakPassword =
      'This password does not meet all the criteria.';

  static String _key(String email) => email.trim().toLowerCase();

  /// SMS NOTE: kept off on purpose. Real SMS needs an SMS provider (cost per
  /// message, possible PH sender registration), server-side sending and
  /// checking of the code, and a schema change so a phone-verified Reporting
  /// User is allowed (see ck_users_reporter_verified). Until that exists and
  /// is tested end to end, the "use SMS instead" option stays hidden.
  @override
  bool get canSendSms => false;

  @override
  Future<LogInResult> logIn(String email, String password) async {
    final String key = _key(email);

    final Map<String, dynamic> check = await _rpc('account_sign_in_check', {
      'p_email': key,
    });
    if (check['status'] == 'locked') {
      return LogInLocked(_time(check['locked_until']));
    }

    bool isPasswordRight;
    try {
      await _client.auth
          .signInWithPassword(email: key, password: password)
          .timeout(_timeout);
      isPasswordRight = true;
    } on AuthRetryableFetchException catch (error) {
      _throwRetryable('Log in', error);
    } on AuthApiException catch (error) {
      _throwIfNotARefusal(error);
      isPasswordRight = false;
    } on AuthException catch (error) {
      _report('Log in', error);
      throw const AccountServiceFailure(_serverError);
    } catch (error) {
      _report('Log in', error);
      throw const AccountServiceOffline();
    }

    if (!isPasswordRight) {
      final Map<String, dynamic> failed = await _rpc(
        'account_record_failed_sign_in',
        {'p_email': key},
      );
      if (failed['status'] == 'locked') {
        return LogInLocked(_time(failed['locked_until']));
      }
      return LogInIncorrect((failed['attempts_left'] as num?)?.toInt() ?? 2);
    }

    final Map<String, dynamic> signedIn;
    try {
      signedIn = await _rpc('account_record_sign_in');
    } catch (_) {
      await _signOutQuietly();
      rethrow;
    }
    switch (signedIn['status']) {
            case 'ok':
        final AccountRole? role = _role(signedIn['role']);
        if (role == null) {
          // The UFD sends an unknown role to Access Denied.
          await _signOutQuietly();
          throw const AccountServiceFailure(
            'This account cannot be used to log in. Contact the iTracePH '
            'Admin at itraceph.support@gmail.com.',
          );
        }
        await _openBackendSession();
        return LogInSucceeded(
          role,
          profile: AccountProfile(
            name: (signedIn['name'] as String?) ?? key,
            email: (signedIn['email'] as String?) ?? key,
            role: role,
            city: signedIn['city'] as String?,
          ),
        );
      case 'suspended':
        await _signOutQuietly();
        return const LogInSuspended();
      case 'locked':
        await _signOutQuietly();
        return LogInLocked(_time(signedIn['locked_until']));
      default:
        // Signed in to Supabase Auth without an iTracePH account.
        await _signOutQuietly();
        return const LogInIncorrect(2);
    }
  }

  @override
  Future<DateTime?> lockedUntil(String email) async {
    final Map<String, dynamic> check = await _rpc('account_sign_in_check', {
      'p_email': _key(email),
    });
    return check['status'] == 'locked' ? _time(check['locked_until']) : null;
  }

  @override
  Future<EmailStatus> emailStatus(String email) async {
    final Map<String, dynamic> status = await _rpc('account_email_status', {
      'p_email': _key(email),
    });
    switch (status['status']) {
      case 'registered':
        return const EmailRegistered();
      case 'restricted':
        return EmailRestricted(status['reason'] as String? ?? '');
      default:
        return const EmailAvailable();
    }
  }

  @override
  Future<CodeRequest> sendRegistrationCode(
    RegistrationDetails details, {
    CodeChannel channel = CodeChannel.email,
    bool resend = false,
  }) async {
    if (channel == CodeChannel.sms) {
      throw const AccountServiceFailure(
        'SMS codes are not available yet. Use your email instead.',
      );
    }
    final String key = _key(details.email);
    return _sendCode(() async {
      if (resend) {
        await _client.auth.resend(type: OtpType.signup, email: key);
      } else {
        // The form travels with the sign-up. The database checks it again
        // and creates the account only after the code is verified.
        await _client.auth.signUp(
          email: key,
          password: details.password,
          data: _registrationData(details),
        );
      }
    });
  }

  @override
  Future<bool> verifyRegistrationCode(
    RegistrationDetails details,
    String code,
  ) async {
    final bool isRight = await _verify(OtpType.signup, details.email, code);
    // The account now exists. Account Created asks the user to log in.
    if (isRight) await _signOutQuietly();
    return isRight;
  }

  @override
  Future<CodeRequest> sendPasswordResetCode(String email) =>
      _sendCode(() => _client.auth.resetPasswordForEmail(_key(email)));

  @override
  Future<bool> verifyPasswordResetCode(String email, String code) =>
      _verify(OtpType.recovery, email, code);

  @override
  Future<void> updatePassword(String email, String newPassword) async {
    try {
      await _client.auth
          .updateUser(UserAttributes(password: newPassword))
          .timeout(_timeout);
    } on AuthRetryableFetchException catch (error) {
      _throwRetryable('Update password', error);
    } on AuthWeakPasswordException {
      throw const AccountServiceFailure(_weakPassword);
    } on AuthApiException catch (error) {
      if (error.code == 'same_password') {
        throw const AccountServiceFailure(
          'Choose a password different from your current one.',
        );
      }
      _report('Update password', error);
      throw const AccountServiceFailure(_serverError);
    } on AuthException catch (error) {
      // No verified reset code (for example the session ended).
      _report('Update password', error);
      throw const AccountServiceFailure(
        'Your reset code has expired. Request a new code and try again.',
      );
    } catch (error) {
      _report('Update password', error);
      throw const AccountServiceOffline();
    }
    // Password Updated asks the user to log in with the new password.
    await _signOutQuietly();
  }

  @override
  Future<void> logOut() async {
    final String? token = _backendToken;
    _backendToken = null;
    BackendSession.end();
    if (token != null) {
      try {
        await _client
            .rpc('account_close_backend_session', params: {'p_token': token})
            .timeout(_timeout);
      } catch (_) {
        // The backend session still ends 15 minutes after log in.
      }
    }
    await _signOutQuietly();
  }

  /// Opens the backend API's session (`user_sessions`, 15 minutes) for the
  /// account that just signed in, and gives its token to the API clients.
  /// Without it the backend refuses every call, so the log in fails too.
  Future<void> _openBackendSession() async {
    final Map<String, dynamic> session;
    try {
      session = await _rpc('account_open_backend_session');
    } catch (_) {
      await _signOutQuietly();
      rethrow;
    }
    final Object? token = session['token'];
    if (token is! String || token.isEmpty) {
      await _signOutQuietly();
      throw const AccountServiceFailure(_serverError);
    }
    _backendToken = token;
    BackendSession.start(token);
  }

  // -------------------------------------------------------------------

  Future<CodeRequest> _sendCode(Future<void> Function() send) async {
    try {
      await send().timeout(_timeout);
      return const CodeSent();
    } on AuthRetryableFetchException catch (error) {
      _throwRetryable('Send code', error);
    } on AuthWeakPasswordException {
      throw const AccountServiceFailure(_weakPassword);
    } on AuthApiException catch (error) {
      final int? wait = _waitSeconds(error.message);
      if (wait != null) return CodeTooSoon(wait);
      if (error.statusCode == '429') {
        throw const AccountServiceFailure(_tooMany);
      }
      _report('Send code', error);
      throw const AccountServiceFailure(_serverError);
    } on AuthException catch (error) {
      _report('Send code', error);
      throw const AccountServiceFailure(_serverError);
    } catch (error) {
      _report('Send code', error);
      throw const AccountServiceOffline();
    }
  }

  Future<bool> _verify(OtpType type, String email, String code) async {
    try {
      await _client.auth
          .verifyOTP(type: type, email: _key(email), token: code)
          .timeout(_timeout);
      return true;
    } on AuthRetryableFetchException catch (error) {
      _throwRetryable('Verify code', error);
    } on AuthApiException catch (error) {
      _throwIfNotARefusal(error);
      return false;
    } on AuthException catch (error) {
      _report('Verify code', error);
      throw const AccountServiceFailure(_serverError);
    } catch (error) {
      _report('Verify code', error);
      throw const AccountServiceOffline();
    }
  }

  /// Supabase Auth reports a lost connection and a server error (5xx) the
  /// same way; only the server error carries a status code. A server that
  /// answered is not "no connection", so the user is not told to check it.
  static Never _throwRetryable(
    String step,
    AuthRetryableFetchException error,
  ) {
    _report(step, error);
    if (error.statusCode != null) {
      throw const AccountServiceFailure(_serverError);
    }
    throw const AccountServiceOffline();
  }

  /// A 4xx answer means "wrong" (password or code); rate limits and server
  /// errors are reported instead.
  static void _throwIfNotARefusal(AuthApiException error) {
    if (error.statusCode == '429') {
      throw const AccountServiceFailure(_tooMany);
    }
    final int status = int.tryParse(error.statusCode ?? '') ?? 400;
    if (status >= 500) throw const AccountServiceFailure(_serverError);
  }

  Future<Map<String, dynamic>> _rpc(
    String function, [
    Map<String, dynamic>? params,
  ]) async {
    try {
      final dynamic result = await _client
          .rpc(function, params: params)
          .timeout(_timeout);
      if (result is Map) return Map<String, dynamic>.from(result);
      _report(function, 'unexpected answer: $result');
      throw const AccountServiceFailure(_serverError);
    } on AccountServiceFailure {
      rethrow;
    } on PostgrestException catch (error) {
      _report(function, error);
      throw const AccountServiceFailure(_serverError);
    } catch (error) {
      _report(function, error);
      throw const AccountServiceOffline();
    }
  }

  /// While running from `flutter run` (debug builds only), prints what really
  /// went wrong, so "Unable to connect" can be traced. Release builds and the
  /// APK print nothing. Never includes the password or the session.
  static void _report(String step, Object error) {
    if (kDebugMode) {
      debugPrint(
        '[iTracePH backend] $step failed: ${error.runtimeType}: $error',
      );
    }
  }

  Future<void> _signOutQuietly() async {
    try {
      await _client.auth.signOut().timeout(_timeout);
    } catch (_) {
      // The session ends on this phone even if the server is not reached.
    }
  }

  static Map<String, dynamic> _registrationData(RegistrationDetails details) {
    final DateTime birth = details.birthdate;
    String two(int value) => value.toString().padLeft(2, '0');
    return {
      'first_name': details.firstName,
      'middle_name': details.middleName,
      'surname': details.surname,
      'birthdate': '${birth.year}-${two(birth.month)}-${two(birth.day)}',
      'sex': details.sex,
      'contact_number': details.contactNumber,
      'city': details.city,
      // Create Account refuses to continue until the box is ticked.
      'privacy_accepted': true,
      'push_notifications': details.pushNotifications,
      'email_notifications': details.emailNotifications,
    };
  }

  /// "For security purposes, you can only request this after 42 seconds."
  static int? _waitSeconds(String message) {
    final RegExpMatch? match = RegExp(r'after (\d+) second').firstMatch(message);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static DateTime _time(Object? value) =>
      DateTime.tryParse(value as String? ?? '')?.toLocal() ??
      DateTime.now().add(const Duration(minutes: 15));

    static AccountRole? _role(Object? value) => switch (value) {
    'reporting_user' => AccountRole.reportingUser,
    'authorized_officer' => AccountRole.authorizedOfficer,
    'admin' => AccountRole.admin,
    _ => null,
  };
}
