import '../../slot1_public_access/models/sample_accounts.dart';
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

/// NOT AUTHENTICATION. Uses the demo account service: the code is the demo
/// code, and the new password works at the next demo log in. Remembers the
/// passwords set while the app runs, so they cannot be used again.
class DemoPasswordChangeService implements PasswordChangeService {
  DemoPasswordChangeService({this._accounts});

  final AccountService? _accounts;
  final Map<String, Set<String>> _used = {
    for (final account in sampleAccounts) account.email: {account.password},
  };

  /// The app's account service at the time of the call (tests replace it).
  AccountService get _service => _accounts ?? accountService;

  static String _key(String email) => email.trim().toLowerCase();

  @override
  Future<CodeRequest> sendCode(String email) =>
      _service.sendPasswordResetCode(email);

  @override
  Future<bool> verifyCode(String email, String code) =>
      _service.verifyPasswordResetCode(email, code);

  @override
  Future<void> changePassword(String email, String newPassword) async {
    final Set<String> used = _used.putIfAbsent(_key(email), () => {});
    if (used.contains(newPassword)) throw const PasswordUsedBefore();
    await _service.updatePassword(email, newPassword);
    used.add(newPassword);
  }
}

/// The service the app uses. main.dart sets the Supabase version when a
/// backend is configured; tests replace it with a fresh demo one.
PasswordChangeService passwordChangeService = DemoPasswordChangeService();
