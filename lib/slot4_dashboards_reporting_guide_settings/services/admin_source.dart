import '../models/admin_models.dart';

/// The session ended, or the person is not the signed-in Admin. The app
/// shows Session expired (Figma 4.43).
class AdminSessionExpired implements Exception {
  const AdminSessionExpired();
}

/// The server could not be reached.
class AdminOffline implements Exception {
  const AdminOffline();
}

/// The report or account is no longer there to act on, for example a report
/// already decided from another device.
class AdminNotFound implements Exception {
  const AdminNotFound(this.message);

  final String message;
}

/// Add Officer: the email already has an account (Figma 4.40).
class AdminEmailTaken implements Exception {
  const AdminEmailTaken();

  static const String message =
      'This email is already registered. Use another email.';
}

/// The server refused the request; [message] can be shown as it is.
class AdminFailure implements Exception {
  const AdminFailure(this.message);

  final String message;
}

/// Reasons for Suspend Account, in the order of the Final Paper (2.3.1.4.1).
/// Details are required for [otherSuspensionReason] (2.3.4.4.3).
/// "User-requested account suspension" matches the wording Slot 1 checks on
/// Registration Restricted.
const String otherSuspensionReason =
    'Other confirmed policy or platform misuse';
const List<String> suspensionReasons = [
  'Fraudulent report activity',
  'Confirmed dummy account',
  'Malicious activity',
  'Attempted system compromise',
  'Evasion of an active suspension',
  otherSuspensionReason,
  'User-requested account suspension',
];

/// Reasons for Return to Officer (Figma 4.32). The note to the officer is
/// always required, so "Other" is explained there.
const List<String> returnReasons = ["Evidence doesn't support the claim", 'Other'];

/// Where the Admin screens read and save (Final Paper 2.3.4.4).
///
/// The Supabase version calls the Admin functions; every rule is checked
/// again on the server, so hiding a button is never the only protection.
abstract interface class AdminSource {
  Future<AdminAccount> account();
  Future<AdminDashboard> dashboard();
  Future<List<ScreeningItem>> screeningQueue();
  Future<ScreeningDetails> screeningDetails(String screeningId);
  Future<ScreeningDecision> approve(String screeningId);
  Future<ScreeningDecision> returnToOfficer(
    String screeningId, {
    required String reason,
    required String note,
  });

  /// A short-lived link that opens or downloads [file].
  Future<Uri> evidenceLink(EvidenceFile file);
  Future<List<ManagedUser>> users();
  Future<ManagedUser> suspend(
    String userId, {
    required String reason,
    String? details,
  });
  Future<ManagedUser> reactivate(String userId);
  Future<List<OfficerAccount>> officers();
  Future<AddedOfficer> addOfficer(NewOfficer officer);
}

/// The app was built without the Supabase settings
/// (`--dart-define-from-file=env/supabase.json`), so there is no server.
/// Every Admin screen shows its error with Retry; nothing made up is shown
/// and nothing is saved.
class NotConnectedAdminSource implements AdminSource {
  const NotConnectedAdminSource();

  static Never _offline() => throw const AdminOffline();

  @override
  Future<AdminAccount> account() async => _offline();

  @override
  Future<AdminDashboard> dashboard() async => _offline();

  @override
  Future<List<ScreeningItem>> screeningQueue() async => _offline();

  @override
  Future<ScreeningDetails> screeningDetails(String screeningId) async =>
      _offline();

  @override
  Future<ScreeningDecision> approve(String screeningId) async => _offline();

  @override
  Future<ScreeningDecision> returnToOfficer(
    String screeningId, {
    required String reason,
    required String note,
  }) async => _offline();

  @override
  Future<Uri> evidenceLink(EvidenceFile file) async => _offline();

  @override
  Future<List<ManagedUser>> users() async => _offline();

  @override
  Future<ManagedUser> suspend(
    String userId, {
    required String reason,
    String? details,
  }) async => _offline();

  @override
  Future<ManagedUser> reactivate(String userId) async => _offline();

  @override
  Future<List<OfficerAccount>> officers() async => _offline();

  @override
  Future<AddedOfficer> addOfficer(NewOfficer officer) async => _offline();
}

/// The source the app uses. main.dart sets the Supabase version when the
/// app is built with the Supabase settings; tests may replace it.
AdminSource adminSource = const NotConnectedAdminSource();
