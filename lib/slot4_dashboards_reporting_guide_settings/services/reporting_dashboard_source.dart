import '../../slot1_public_access/models/account.dart';
import '../models/reporting_dashboard.dart';
import 'reporting_profile_source.dart';

/// The data of the Reporting User Dashboard.
///
/// The controller only sees this interface. The Supabase version reads the
/// signed-in user's own reports. [load] may throw when the server cannot be
/// reached; the dashboard then shows Retry.
abstract interface class ReportingDashboardSource {
  /// The dashboard of the signed-in Reporting User. [profile] is the account
  /// from the log in, when the app has it.
  Future<ReportingDashboard> load(AccountProfile? profile);
}

/// The app was built without the Supabase settings
/// (`--dart-define-from-file=env/supabase.json`), so there is no server to
/// read from. The dashboard shows "Unable to load your reports" with Retry;
/// it never shows made-up reports.
class NotConnectedReportingDashboardSource implements ReportingDashboardSource {
  const NotConnectedReportingDashboardSource();

  @override
  Future<ReportingDashboard> load(AccountProfile? profile) async =>
      throw const ProfileOffline();
}

/// The source the app uses. main.dart sets the Supabase version when the
/// app is built with the Supabase settings; tests may replace it.
ReportingDashboardSource reportingDashboardSource =
    const NotConnectedReportingDashboardSource();
