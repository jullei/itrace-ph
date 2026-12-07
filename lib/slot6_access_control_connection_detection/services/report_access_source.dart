import '../../slot5_incident_management/services/refreshable.dart';
import '../models/report_access.dart';
import '../models/sample_report_access.dart';
import 'api_client.dart';
import 'slot6_json.dart';
import 'slot6_live.dart';

/// Where report details for the officer views come from.
///
/// Screens and controllers only see this interface. Today it reads sample
/// data; a backend version can replace [reportAccessSource] later without
/// touching the views. A network version would likely return a Future and
/// need a loading state in the view.
abstract interface class ReportAccessSource {
  /// The report with [reference], or null if there is none.
  ReportAccess? find(String reference);

  /// Who is shown as viewing a report. A backend would use the signed-in
  /// officer.
  String get viewingOfficer;
}

/// Reads the static sample reports. No network, no storage.
class SampleReportAccessSource implements ReportAccessSource {
  const SampleReportAccessSource();

  @override
  ReportAccess? find(String reference) => sampleReportAccess[reference];

  @override
  String get viewingOfficer => sampleViewingOfficer;
}

/// The source the app uses. Replace this one line to use a backend.
/// Reads one report by reference from the backend. The server decides what
/// this officer may see: the full report in their city, the limited view
/// (no reporter) for another city's Verified or Resolved report.
///
/// Set [reference], then [refresh].
class HttpReportAccessSource implements ReportAccessSource, Refreshable {
  String reference = '';

  ReportAccess? _report;

  @override
  String get viewingOfficer => 'You';

  @override
  ReportAccess? find(String reference) {
    final ReportAccess? report = _report;
    return report != null && report.reference == reference ? report : null;
  }

  @override
  Future<void> refresh() async {
    _report = null;
    if (reference.isEmpty) return;
    _report = Slot6Json.reportAccess(
      await Slot6Api.get('/reports/$reference/view'),
    );
  }
}

/// The source the app uses: the backend when the app is started with
/// SLOT5_API_URL, otherwise the sample.
final ReportAccessSource reportAccessSource = slot6IsLive
    ? HttpReportAccessSource()
    : const SampleReportAccessSource();
