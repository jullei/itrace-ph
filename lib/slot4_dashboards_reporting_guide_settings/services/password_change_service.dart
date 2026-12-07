import '../../slot1_public_access/services/account_service.dart';

/// Change Password refused the new password: the account has used it for
/// iTracePH before (Final Paper 2.3.4.3).
class PasswordUsedBefore implements Exception {
  const PasswordUsedBefore();

  @override
  String toString() => 'PasswordUsedBefore';
}

/// Change Password while logged in (Final Paper 2.3.4.3): the same code
/// check as Forgot Password, then the new password. Unlike Forgot Password,
/// the user stays logged in.
///
/// Every method may throw [AccountServiceOffline] or
/// [AccountServiceFailure], as the Slot 1 account service does.
abstract interface class PasswordChangeService {
  /// Sends a 6-digit code to [email], the account's registered email.
  Future<CodeRequest> sendCode(String email);

  /// Checks the code. True when it is right.
  Future<bool> verifyCode(String email, String code);

  /// Sets [newPassword] after a verified code. Throws [PasswordUsedBefore]
  /// when the account has used it before.
  Future<void> changePassword(String email, String newPassword);
}

/// The app was built without the Supabase settings
/// (`--dart-define-from-file=env/supabase.json`), so no code can be sent and
/// no password changed. Change Password shows its connection error.
class NotConnectedPasswordChangeService implements PasswordChangeService {
  const NotConnectedPasswordChangeService();

  @override
  Future<CodeRequest> sendCode(String email) async =>
      throw const AccountServiceOffline();

  @override
  Future<bool> verifyCode(String email, String code) async =>
      throw const AccountServiceOffline();

  @override
  Future<void> changePassword(String email, String newPassword) async =>
      throw const AccountServiceOffline();
}

/// The service the app uses. main.dart sets the Supabase version when the
/// app is built with the Supabase settings; tests may replace it.
PasswordChangeService passwordChangeService =
    const NotConnectedPasswordChangeService();
