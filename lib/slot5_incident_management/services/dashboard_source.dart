import '../models/dashboard_summary.dart';
import '../models/sample_personnel_data.dart';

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

/// The source the app uses. Replace this one line to use a backend.
const DashboardSource dashboardSource = SampleDashboardSource();
