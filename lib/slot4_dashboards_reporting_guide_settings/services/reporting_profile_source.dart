import '../../slot1_public_access/models/account.dart';
import '../models/reporting_profile.dart';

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
/// saves the signed-in user's own account. Every method may throw
/// [ProfileOffline], [ProfileSessionExpired] or [ProfileFailure].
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

/// The app was built without the Supabase settings
/// (`--dart-define-from-file=env/supabase.json`), so there is no server.
/// Profile & Settings shows its error with Retry, and nothing is saved; it
/// never shows a made-up profile.
class NotConnectedReportingProfileSource implements ReportingProfileSource {
  const NotConnectedReportingProfileSource();

  @override
  Future<ReportingProfile> load(AccountProfile? account) async =>
      throw const ProfileOffline();

  @override
  Future<ReportingProfile> savePersonalInformation(
    ReportingProfile current,
    PersonalInformation details,
  ) async => throw const ProfileOffline();

  @override
  Future<ReportingProfile> setNotifications(
    ReportingProfile current, {
    bool? push,
    bool? email,
  }) async => throw const ProfileOffline();
}

/// The source the app uses. main.dart sets the Supabase version when the
/// app is built with the Supabase settings; tests may replace it.
ReportingProfileSource reportingProfileSource =
    const NotConnectedReportingProfileSource();
