import '../models/account.dart';
import '../models/sample_accounts.dart';

/// The answer to a log-in attempt.
sealed class LogInResult {
  const LogInResult();
}

/// The details are correct and the account is active.
class LogInSucceeded extends LogInResult {
  const LogInSucceeded(this.role, {this.profile});

  final AccountRole role;

  /// Who signed in: name, email and city, as the account holds them.
  final AccountProfile? profile;
}

/// The details are correct but the account is suspended.
class LogInSuspended extends LogInResult {
  const LogInSuspended();
}

/// The email or password is wrong. [attemptsLeft] before the lockout.
class LogInIncorrect extends LogInResult {
  const LogInIncorrect(this.attemptsLeft);

  final int attemptsLeft;
}

/// Too many failed attempts. Logging in is blocked until [until].
class LogInLocked extends LogInResult {
  const LogInLocked(this.until);

  final DateTime until;
}

/// Whether an email can be used to register or recover an account.
sealed class EmailStatus {
  const EmailStatus();
}

/// No account uses the email.
class EmailAvailable extends EmailStatus {
  const EmailAvailable();
}

/// An active account uses the email.
class EmailRegistered extends EmailStatus {
  const EmailRegistered();
}

/// The email belongs to a restricted (suspended) account, for [reason].
class EmailRestricted extends EmailStatus {
  const EmailRestricted(this.reason);

  final String reason;
}

/// The answer to sending a verification code.
sealed class CodeRequest {
  const CodeRequest();
}

/// A new code was sent; the earlier one no longer works.
class CodeSent extends CodeRequest {
  const CodeSent();
}

/// A code was sent less than a minute ago. Try again in [seconds].
class CodeTooSoon extends CodeRequest {
  const CodeTooSoon(this.seconds);

  final int seconds;
}

/// Shown when the server cannot be reached (QA 1.3.24, 1.5.17).
const String connectionProblemMessage =
    'Unable to connect. Check your connection and try again.';

/// The server could not be reached (no internet connection or the server is
/// down). Nothing was saved or counted.
class AccountServiceOffline implements Exception {
  const AccountServiceOffline();

  @override
  String toString() => 'AccountServiceOffline';
}

/// The server refused the request; [message] is shown to the user.
class AccountServiceFailure implements Exception {
  const AccountServiceFailure(this.message);

  final String message;

  @override
  String toString() => 'AccountServiceFailure: $message';
}

/// Accounts, log in, registration and verification codes.
///
/// Controllers only see this interface. [SupabaseAccountService] uses the
/// real backend; [DemoAccountService] uses the sample accounts in memory for
/// tests and for builds without a backend. Every method may throw
/// [AccountServiceOffline] or [AccountServiceFailure].
abstract interface class AccountService {
  /// Whether registration codes can be sent by SMS ("Use SMS instead").
  bool get canSendSms;

  /// Checks the email and password (Final Paper 2.3.1 and 3.3.1). The lock
  /// is checked before the password, suspension after it.
  Future<LogInResult> logIn(String email, String password);

  /// When the lockout of [email] ends, or null if it is not locked.
  Future<DateTime?> lockedUntil(String email);

  /// For Create Account and Forgot Password.
  Future<EmailStatus> emailStatus(String email);

  /// Sends the registration code to the email (or by SMS). With [resend],
  /// sends a new code for the same registration.
  Future<CodeRequest> sendRegistrationCode(
    RegistrationDetails details, {
    CodeChannel channel = CodeChannel.email,
    bool resend = false,
  });

  /// Checks the registration code. When it is right, the Reporting User
  /// account is created and activated.
  Future<bool> verifyRegistrationCode(RegistrationDetails details, String code);

  /// Sends a password-reset code to the registered email.
  Future<CodeRequest> sendPasswordResetCode(String email);

  /// Checks the password-reset code. When it is right, [updatePassword] may
  /// set the new password.
  Future<bool> verifyPasswordResetCode(String email, String code);

  /// Sets the new password after a verified reset code.
  Future<void> updatePassword(String email, String newPassword);

  /// Ends the signed-in session.
  Future<void> logOut();
}

/// NOT AUTHENTICATION. Checks typed values against the sample accounts in
/// memory. Nothing is sent, and closing the app forgets every change. Used
/// by the tests and by builds without a backend configured.
class DemoAccountService implements AccountService {
  DemoAccountService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Consecutive failed attempts allowed (Final Paper 3.3.1).
  static const int maxAttempts = 3;
  static const Duration lockDuration = Duration(minutes: 15);

  final DateTime Function() _clock;

  final Map<String, DemoAccount> _accounts = {
    for (final account in sampleAccounts) account.email: account,
  };
  final Map<String, int> _failures = {};
  final Map<String, DateTime> _locks = {};

  static String _key(String email) => email.trim().toLowerCase();

  @override
  bool get canSendSms => true;

  @override
  Future<LogInResult> logIn(String email, String password) async {
    final String key = _key(email);
    final DateTime? until = _lockEnd(key);
    if (until != null) return LogInLocked(until);

    final DemoAccount? account = _accounts[key];
    if (account == null || account.password != password) {
      final int failures = (_failures[key] ?? 0) + 1;
      if (failures >= maxAttempts) {
        _failures.remove(key);
        final DateTime end = _clock().add(lockDuration);
        _locks[key] = end;
        return LogInLocked(end);
      }
      _failures[key] = failures;
      return LogInIncorrect(maxAttempts - failures);
    }

    // A successful log-in resets the counter.
    _failures.remove(key);
    if (account.status == AccountStatus.suspended) {
      return const LogInSuspended();
    }
    return LogInSucceeded(
      account.role,
      profile: AccountProfile(
        name: account.name ?? account.email,
        email: account.email,
        role: account.role,
      ),
    );
  }

  DateTime? _lockEnd(String key) {
    final DateTime? until = _locks[key];
    if (until == null) return null;
    if (!until.isAfter(_clock())) {
      _locks.remove(key);
      return null;
    }
    return until;
  }

  @override
  Future<DateTime?> lockedUntil(String email) async => _lockEnd(_key(email));

  @override
  Future<EmailStatus> emailStatus(String email) async {
    final String key = _key(email);
    final String? restriction = sampleRestrictions[key];
    if (restriction != null) return EmailRestricted(restriction);
    if (_accounts.containsKey(key)) return const EmailRegistered();
    return const EmailAvailable();
  }

  @override
  Future<CodeRequest> sendRegistrationCode(
    RegistrationDetails details, {
    CodeChannel channel = CodeChannel.email,
    bool resend = false,
  }) async => const CodeSent();

  @override
  Future<bool> verifyRegistrationCode(
    RegistrationDetails details,
    String code,
  ) async {
    if (code != demoVerificationCode) return false;
    final String key = _key(details.email);
    _accounts[key] = DemoAccount(
      email: key,
      password: details.password,
      role: AccountRole.reportingUser,
      contactNumber: details.contactNumber,
    );
    return true;
  }

  @override
  Future<CodeRequest> sendPasswordResetCode(String email) async =>
      const CodeSent();

  @override
  Future<bool> verifyPasswordResetCode(String email, String code) async =>
      code == demoVerificationCode;

  @override
  Future<void> updatePassword(String email, String newPassword) async {
    final String key = _key(email);
    final DemoAccount? account = _accounts[key];
    if (account != null) _accounts[key] = account.withPassword(newPassword);
  }

  @override
  Future<void> logOut() async {}
}

/// The service the app uses. main.dart sets the Supabase version when a
/// backend is configured; tests replace it with a fresh demo one.
AccountService accountService = DemoAccountService();
