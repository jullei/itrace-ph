import '../../slot1_public_access/models/account.dart';
import '../models/reporting_dashboard.dart';
import '../models/sample_reporting_dashboard.dart';

/// The data of the Reporting User Dashboard.
///
/// The controller only sees this interface. The Supabase version reads the
/// signed-in user's own reports; [DemoReportingDashboardSource] uses the
/// sample data, for the tests and for builds without a backend. [load] may
/// throw when the server cannot be reached; the dashboard then shows Retry.
abstract interface class ReportingDashboardSource {
  /// The dashboard of the signed-in Reporting User. [profile] is the account
  /// from the log in, when the app has it.
  Future<ReportingDashboard> load(AccountProfile? profile);
}

/// NOT REAL DATA. The demo Reporting User gets the Figma 4.1 dashboard;
/// every other account (for example one just registered) has no reports.
class DemoReportingDashboardSource implements ReportingDashboardSource {
  DemoReportingDashboardSource({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<ReportingDashboard> load(AccountProfile? profile) async {
    final String email = profile?.email.trim().toLowerCase() ?? '';
    if (profile == null || email == sampleReportingUserEmail) {
      return sampleReportingDashboard(_clock());
    }
    final List<String> words = profile.name.trim().split(RegExp(r'\s+'));
    return ReportingDashboard(
      firstName: words.first,
      surname: words.length > 1 ? words.last : '',
    );
  }
}

/// The source the app uses. main.dart sets the Supabase version when a
/// backend is configured; tests may replace it.
ReportingDashboardSource reportingDashboardSource =
    DemoReportingDashboardSource();
