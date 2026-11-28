import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/sample_personnel_data.dart';
import '../models/sample_report_details.dart';

/// Where submitted reports and their details come from (Figma 5.1-5.5).
///
/// Controllers only see this interface; a backend version can replace
/// [incidentReportSource] later.
abstract interface class IncidentReportSource {
  /// All reports, newest first.
  List<IncidentReport> get reports;

  /// The report with [reference], or null if there is none.
  IncidentReport? find(String reference);

  /// The full details of [reference], or null if there are none.
  ReportDetails? findDetails(String reference);
}

/// Reads the static sample reports. No network, no storage.
class SampleIncidentReportSource implements IncidentReportSource {
  const SampleIncidentReportSource();

  @override
  List<IncidentReport> get reports => sampleReports;

  @override
  IncidentReport? find(String reference) {
    for (final IncidentReport report in sampleReports) {
      if (report.reference == reference) return report;
    }
    return null;
  }

  @override
  ReportDetails? findDetails(String reference) =>
      sampleReportDetails[reference];
}

/// The source the app uses. Replace this one line to use a backend.
const IncidentReportSource incidentReportSource = SampleIncidentReportSource();
