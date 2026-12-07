import '../../slot1_public_access/models/account.dart';
import '../models/reporting_profile.dart';
import '../models/sample_reporting_dashboard.dart';
import '../models/sample_reporting_profile.dart';

/// The server could not be reached. Nothing was saved.
class ProfileOffline implements Exception {
  const ProfileOffline();

  @override
  String toString() => 'ProfileOffline';
}

/// The session ended (15 minutes after log in, as the Final Paper
/// requires), so nothing was saved. The app shows Session expired (Figma
/// 4.18).
class ProfileSessionExpired implements Exception {
  const ProfileSessionExpired();

  @override
  String toString() => 'ProfileSessionExpired';
}

/// The server refused or failed; [message] is shown to the user.
class ProfileFailure implements Exception {
  const ProfileFailure(this.message);

  final String message;

  @override
  String toString() => 'ProfileFailure: $message';
}

/// The Reporting User's own account for Profile & Settings (Final Paper
/// 2.3.4.3).
///
/// Controllers only see this interface. The Supabase version reads and
/// saves the signed-in user's own account; [DemoReportingProfileSource]
/// keeps the sample profile in memory, for the tests and for builds without
/// a backend. Every method may throw [ProfileOffline],
/// [ProfileSessionExpired] or [ProfileFailure].
abstract interface class ReportingProfileSource {
  /// The signed-in Reporting User's profile. [account] is the account from
  /// the log in, when the app has it.
  Future<ReportingProfile> load(AccountProfile? account);

  /// Saves Personal Information and returns the profile as saved.
  Future<ReportingProfile> savePersonalInformation(
    ReportingProfile current,
    PersonalInformation details,
  );

  /// Saves one or both notification switches right away and returns the
  /// profile as saved.
  Future<ReportingProfile> setNotifications(
    ReportingProfile current, {
    bool? push,
    bool? email,
  });
}

/// NOT REAL DATA. The demo Reporting User gets the Figma 4.13 profile;
/// other accounts get what the log in knows (their name and city). Saved
/// changes last until the app closes.
class DemoReportingProfileSource implements ReportingProfileSource {
  final Map<String, ReportingProfile> _saved = {};

  static String _key(String email) => email.trim().toLowerCase();

  /// The profile saved for [email] while the app runs, or null when it was
  /// never changed. The demo dashboard shows the saved name.
  ReportingProfile? savedProfile(String email) => _saved[_key(email)];

  @override
  Future<ReportingProfile> load(AccountProfile? account) async {
    final String key = _key(account?.email ?? sampleReportingUserEmail);
    final ReportingProfile? saved = _saved[key];
    if (saved != null) return saved;
    if (account == null || key == sampleReportingUserEmail) {
      return sampleReportingProfile();
    }
    final List<String> words = account.name.trim().split(RegExp(r'\s+'));
    return ReportingProfile(
      details: PersonalInformation(
        firstName: words.first,
        surname: words.length > 1 ? words.last : '',
        city: account.city ?? '',
        birthdate: null,
        sex: '',
      ),
      email: account.email,
      role: account.role,
    );
  }

  @override
  Future<ReportingProfile> savePersonalInformation(
    ReportingProfile current,
    PersonalInformation details,
  ) async => _keep(current.copyWith(details: details));

  @override
  Future<ReportingProfile> setNotifications(
    ReportingProfile current, {
    bool? push,
    bool? email,
  }) async => _keep(
    (_saved[_key(current.email)] ?? current).copyWith(
      pushNotifications: push,
      emailNotifications: email,
    ),
  );

  ReportingProfile _keep(ReportingProfile profile) =>
      _saved[_key(profile.email)] = profile;
}

/// The source the app uses. main.dart sets the Supabase version when a
/// backend is configured; tests replace it with a fresh demo one.
ReportingProfileSource reportingProfileSource = DemoReportingProfileSource();
