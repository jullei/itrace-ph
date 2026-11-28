import '../models/report_access.dart';
import '../models/sample_report_access.dart';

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
const ReportAccessSource reportAccessSource = SampleReportAccessSource();
