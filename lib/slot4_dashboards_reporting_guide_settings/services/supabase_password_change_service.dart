import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../slot1_public_access/services/account_service.dart';
import 'password_change_service.dart';

/// Change Password on Supabase (supabase/README.md, section 7).
///
/// The code is sent and checked exactly as in Forgot Password, through the
/// Slot 1 account service. The new password is first checked against the
/// account's earlier passwords, then given to Supabase Auth. The user is
/// not signed out afterwards.
class SupabasePasswordChangeService implements PasswordChangeService {
  SupabasePasswordChangeService(
    this._client, {
    this._accounts,
    this._timeout = const Duration(seconds: 15),
  });

  final SupabaseClient _client;
  final AccountService? _accounts;
  final Duration _timeout;

  static const String _serverError =
      'Something went wrong on our side. Please try again.';
  static const String _codeExpired =
      'Your reset code has expired. Request a new code and try again.';

  AccountService get _service => _accounts ?? accountService;

  @override
  Future<CodeRequest> sendCode(String email) =>
      _service.sendPasswordResetCode(email);

  @override
  Future<bool> verifyCode(String email, String code) =>
      _service.verifyPasswordResetCode(email, code);

  @override
  Future<void> changePassword(String email, String newPassword) async {
    if (await _usedBefore(newPassword)) throw const PasswordUsedBefore();
    try {
      await _client.auth
          .updateUser(UserAttributes(password: newPassword))
          .timeout(_timeout);
    } on AuthRetryableFetchException catch (error) {
      _report('Change password', error);
      if (error.statusCode != null) {
        throw const AccountServiceFailure(_serverError);
      }
      throw const AccountServiceOffline();
    } on AuthWeakPasswordException {
      throw const AccountServiceFailure(
        'This password does not meet all the criteria.',
      );
    } on AuthApiException catch (error) {
      // Supabase Auth's own check: the same as the current password.
      if (error.code == 'same_password') throw const PasswordUsedBefore();
      _report('Change password', error);
      throw const AccountServiceFailure(_serverError);
    } on AuthException catch (error) {
      // No verified code any more (for example the session ended).
      _report('Change password', error);
      throw const AccountServiceFailure(_codeExpired);
    } catch (error) {
      _report('Change password', error);
      throw const AccountServiceOffline();
    }
  }

  Future<bool> _usedBefore(String password) async {
    try {
      final dynamic answer = await _client
          .rpc('account_password_used_before', params: {'p_password': password})
          .timeout(_timeout);
      return answer == true;
    } on PostgrestException catch (error) {
      _report('Check earlier passwords', error);
      if (error.code == '42501') {
        throw const AccountServiceFailure(_codeExpired);
      }
      throw const AccountServiceFailure(_serverError);
    } catch (error) {
      _report('Check earlier passwords', error);
      throw const AccountServiceOffline();
    }
  }

  /// In debug builds only, prints what went wrong. Never the password.
  static void _report(String step, Object error) {
    if (kDebugMode) {
      debugPrint(
        '[iTracePH backend] $step failed: ${error.runtimeType}: $error',
      );
    }
  }
}
