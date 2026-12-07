import '../../slot1_public_access/models/account.dart';
import '../models/reporting_dashboard.dart';
import '../models/reporting_profile.dart';
import '../models/sample_reporting_dashboard.dart';
import 'reporting_profile_source.dart';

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
/// The name is the one saved in the demo Personal Information, if any.
class DemoReportingDashboardSource implements ReportingDashboardSource {
  DemoReportingDashboardSource({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<ReportingDashboard> load(AccountProfile? profile) async {
    final String email = profile?.email.trim().toLowerCase() ?? '';
    final ReportingDashboard dashboard;
    if (profile == null || email == sampleReportingUserEmail) {
      dashboard = sampleReportingDashboard(_clock());
    } else {
      final List<String> words = profile.name.trim().split(RegExp(r'\s+'));
      dashboard = ReportingDashboard(
        firstName: words.first,
        surname: words.length > 1 ? words.last : '',
      );
    }
    final bool isSample = profile == null || email == sampleReportingUserEmail;
    // A name saved in Personal Information shows at once (Final Paper
    // 2.3.4.3), as it does with the backend.
    final ReportingProfileSource profiles = reportingProfileSource;
    final ReportingProfile? saved = profiles is DemoReportingProfileSource
        ? profiles.savedProfile(isSample ? sampleReportingUserEmail : email)
        : null;
    return saved == null
        ? dashboard
        : dashboard.withName(saved.details.firstName, saved.details.surname);
  }
}

/// The source the app uses. main.dart sets the Supabase version when a
/// backend is configured; tests may replace it.
ReportingDashboardSource reportingDashboardSource =
    DemoReportingDashboardSource();
