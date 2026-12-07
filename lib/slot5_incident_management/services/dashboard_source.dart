import '../models/dashboard_summary.dart';
import '../models/sample_personnel_data.dart';
import 'api_client.dart';
import 'refreshable.dart';
import 'slot5_json.dart';

/// Where the dashboard's greeting and status counts come from (Figma 5.1).
///
/// Controllers only see this interface; a backend version can replace
/// [dashboardSource] later.
abstract interface class DashboardSource {
  /// The officer greeted on the dashboard.
  Officer get officer;

  /// Number of reports in each status.
  List<StatusCount> get statusCounts;
}

/// Reads the static sample data. No network, no storage.
class SampleDashboardSource implements DashboardSource {
  const SampleDashboardSource();

  @override
  Officer get officer => sampleOfficer;

  @override
  List<StatusCount> get statusCounts => sampleStatusCounts;
}

/// Reads the signed-in officer and the status counts from the backend
/// (GET /me and /dashboard). Call [refresh] before reading.
///
/// The loaded data is shared by every instance, so the source can stay `const`.
class HttpDashboardSource implements DashboardSource, Refreshable {
  const HttpDashboardSource();

  static Officer _officer = const Officer(name: '', initials: '');
  static List<StatusCount> _counts = Slot5Json.statusCounts(null);

  @override
  Officer get officer => _officer;

  @override
  List<StatusCount> get statusCounts => _counts;

  @override
  Future<void> refresh() async {
    final Map<String, dynamic> me = await Slot5Api.get('/me');
    final Map<String, dynamic> dash = await Slot5Api.get('/dashboard');
    final String name =
        ((me['officer'] as Map?)?['name'] as String?) ?? 'Officer';
    _officer = Officer(
      name: 'Officer $name',
      initials: Slot5Json.initials(name),
    );
    _counts = Slot5Json.statusCounts(
      (dash['counts'] as Map?)?.cast<String, dynamic>(),
    );
  }
}

/// The source the app uses: the backend when the app is run with
/// SLOT5_API_URL (env/supabase.json), the sample otherwise (tests).
const DashboardSource dashboardSource = bool.hasEnvironment('SLOT5_API_URL')
    ? HttpDashboardSource()
    : SampleDashboardSource();
