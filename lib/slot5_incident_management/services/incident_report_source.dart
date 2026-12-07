import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/sample_personnel_data.dart';
import '../models/sample_report_details.dart';
import 'api_client.dart';
import 'refreshable.dart';
import 'slot5_json.dart';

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

/// Reads the officer's city reports from the backend (GET /reports and
/// GET /reports/:id). Call [refresh] before reading.
///
/// Refresh loads the list and then every report's details, because the app's
/// router reads details at once. The loaded data is shared by every
/// instance, so the source can stay `const`.
class HttpIncidentReportSource implements IncidentReportSource, Refreshable {
  const HttpIncidentReportSource();

  static List<IncidentReport> _reports = const [];
  static final Map<String, ReportDetails> _details = {};
  static final Map<String, String> _ids = {};

  /// The database ID behind an ITP- reference, for the action calls.
  static String? idFor(String reference) => _ids[reference];

  @override
  List<IncidentReport> get reports => _reports;

  @override
  IncidentReport? find(String reference) {
    for (final IncidentReport report in _reports) {
      if (report.reference == reference) return report;
    }
    return null;
  }

  @override
  ReportDetails? findDetails(String reference) => _details[reference];

  @override
  Future<void> refresh() async {
    final Map<String, dynamic> list = await Slot5Api.get('/reports');
    final List<IncidentReport> reports = [];
    final Map<String, String> ids = {};
    for (final Object? row in (list['reports'] as List? ?? const [])) {
      if (row is! Map<String, dynamic>) continue;
      final IncidentReport? report = Slot5Json.report(row);
      if (report == null) continue;
      reports.add(report);
      ids[report.reference] = row['report_id'] as String;
    }

    // A report whose details cannot be loaded stays in the list without them.
    final Map<String, ReportDetails> details = {};
    await Future.wait([
      for (final MapEntry<String, String> e in ids.entries)
        () async {
          try {
            details[e.key] = Slot5Json.details(
              await Slot5Api.get('/reports/${e.value}'),
            );
          } catch (_) {
            // Leave this report without details.
          }
        }(),
    ]);

    _reports = reports;
    _ids
      ..clear()
      ..addAll(ids);
    _details
      ..clear()
      ..addAll(details);
  }
}

/// The source the app uses: the backend when the app is run with
/// SLOT5_API_URL (env/supabase.json), the sample otherwise (tests).
const IncidentReportSource incidentReportSource =
    bool.hasEnvironment('SLOT5_API_URL')
    ? HttpIncidentReportSource()
    : SampleIncidentReportSource();
