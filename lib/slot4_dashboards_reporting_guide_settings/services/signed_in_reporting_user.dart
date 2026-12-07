import '../../slot1_public_access/models/account.dart';

/// The Reporting User who logged in, as the log in gave it.
///
/// The dashboard keeps it here, so tabs opened without arguments (Profile
/// & Settings) know which account logged in. Log out and an expired
/// session clear it. The Supabase sources read the account of the
/// signed-in session itself.
abstract final class SignedInReportingUser {
  static AccountProfile? current;
}
