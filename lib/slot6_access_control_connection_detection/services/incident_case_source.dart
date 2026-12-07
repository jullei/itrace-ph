import '../../slot5_incident_management/services/refreshable.dart';
import '../models/case_report.dart';
import '../models/incident_case.dart';
import '../models/sample_incident_cases.dart';
import 'api_client.dart';
import 'slot6_json.dart';
import 'slot6_live.dart';

/// Where incident cases and the reports that can join them come from
/// (Figma 6.3 and 6.6).
///
/// Controllers only see this interface; a backend version can replace
/// [incidentCaseSource] later.
abstract interface class IncidentCaseSource {
  /// The case [caseNumber], or null if there is none.
  IncidentCase? find(String caseNumber);

  /// The report [reference] as it appears in a case, or null.
  CaseReport? findLinkableReport(String reference);

  /// Who is shown as confirming a link. A backend would use the signed-in
  /// officer.
  String get confirmingOfficer;
}

/// Reads the static sample cases. No network, no storage.
class SampleIncidentCaseSource implements IncidentCaseSource {
  const SampleIncidentCaseSource();

  @override
  IncidentCase? find(String caseNumber) => sampleIncidentCases[caseNumber];

  @override
  CaseReport? findLinkableReport(String reference) =>
      sampleLinkableReports[reference];

  @override
  String get confirmingOfficer => sampleConfirmingOfficer;
}

/// Reads cases from the backend, one case at a time.
///
/// Use [loadCase] (or a [CaseLoader] in a RefreshGate) before [find].
class HttpIncidentCaseSource implements IncidentCaseSource {
  HttpIncidentCaseSource();

  final Map<String, IncidentCase> _cases = {};

  /// The signed-in officer's name is not known to this source, so the
  /// activity line says "You".
  @override
  String get confirmingOfficer => 'You';

  Future<void> loadCase(String caseNumber) async {
    final Map<String, dynamic> json = await Slot6Api.get('/cases/$caseNumber');
    _cases[caseNumber] = Slot6Json.incidentCase(json);
  }

  /// Keeps a case the server returned, for example after Add Report.
  void store(IncidentCase incidentCase) =>
      _cases[incidentCase.caseNumber] = incidentCase;

  @override
  IncidentCase? find(String caseNumber) => _cases[caseNumber];

  /// The backend's case already contains every linked report.
  @override
  CaseReport? findLinkableReport(String reference) => null;
}

/// Loads one case before its screen is drawn. Put it in a RefreshGate.
class CaseLoader implements Refreshable {
  const CaseLoader(this.source, this.caseNumber);

  final IncidentCaseSource source;
  final String caseNumber;

  @override
  Future<void> refresh() async {
    final IncidentCaseSource s = source;
    if (s is HttpIncidentCaseSource) await s.loadCase(caseNumber);
  }
}

/// The source the app uses: the backend when the app is started with
/// SLOT5_API_URL, otherwise the sample.
final IncidentCaseSource incidentCaseSource = slot6IsLive
    ? HttpIncidentCaseSource()
    : const SampleIncidentCaseSource();
