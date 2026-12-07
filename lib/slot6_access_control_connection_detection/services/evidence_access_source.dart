import '../../slot5_incident_management/services/api_client.dart';
import '../../slot5_incident_management/services/incident_report_source.dart';
import '../../slot5_incident_management/services/refreshable.dart';
import '../models/evidence_access.dart';
import '../models/sample_evidence_access.dart';
import 'api_client.dart';
import 'slot6_json.dart';
import 'slot6_live.dart';

/// Where a report's evidence, permissions and access log come from.
///
/// Views and controllers only see this interface. Today it reads sample
/// data; a backend version can replace [evidenceAccessSource] later. Real
/// permission checks, file access and audit logging belong on the server:
/// a refused request would lead to the Access Denied screen (Figma 6.11).
abstract interface class EvidenceAccessSource {
  /// The evidence of the report [reference], or null if there is none.
  EvidenceAccess? find(String reference);

  /// The report shown when none is chosen, as from the dashboard row.
  String get defaultReference;

  /// Saves officer switches for the report [reportReference]: officer id to
  /// whether they may open its evidence. The sample saves nothing.
  Future<void> saveAccess(String reportReference, Map<String, bool> changes);
}

/// Reads the static sample data. No network, no storage.
class SampleEvidenceAccessSource implements EvidenceAccessSource {
  const SampleEvidenceAccessSource({this.clock});

  /// Tells today's date for the sample's "Today" entry.
  final DateTime Function()? clock;

  @override
  EvidenceAccess? find(String reference) {
    final EvidenceAccess sample = sampleEvidenceAccess(
      (clock ?? DateTime.now)(),
    );
    return reference == sample.reportReference ? sample : null;
  }

  @override
  String get defaultReference => defaultEvidenceReference;

  @override
  Future<void> saveAccess(
    String reportReference,
    Map<String, bool> changes,
  ) async {}
}

/// Reads one report's evidence, switches and access log from the backend.
///
/// Set [reference] (empty: the first report in the officer's list), then
/// [refresh]. Switches are saved with [saveAccess]; the server writes the
/// audit log entry for each one.
class HttpEvidenceAccessSource implements EvidenceAccessSource, Refreshable {
  /// The report to show. Empty: the first one in the officer's list.
  String reference = '';

  EvidenceAccess? _access;

  @override
  String get defaultReference => _access?.reportReference ?? '';

  @override
  EvidenceAccess? find(String reference) {
    final EvidenceAccess? access = _access;
    return access != null && access.reportReference == reference
        ? access
        : null;
  }

  @override
  Future<void> refresh() async {
    _access = null;
    // Loads the officer's reports, which also tells each reference's ID.
    await refreshSource(incidentReportSource);
    String ref = reference;
    if (ref.isEmpty) {
      final reports = incidentReportSource.reports;
      if (reports.isEmpty) return;
      ref = reports.first.reference;
    }
    final String? id = HttpIncidentReportSource.idFor(ref);
    if (id == null) return;

    final List<Map<String, dynamic>> results = await Future.wait([
      Slot5Api.get('/reports/$id/evidence'),
      Slot5Api.get('/reports/$id/evidence-access'),
      Slot6Api.get('/reports/$ref/access-log'),
    ]);
    _access = Slot6Json.evidenceAccess(
      reference: ref,
      title: incidentReportSource.find(ref)?.title ?? ref,
      files: results[0],
      access: results[1],
      log: results[2],
    );
  }

  @override
  Future<void> saveAccess(
    String reportReference,
    Map<String, bool> changes,
  ) async {
    final String? id = HttpIncidentReportSource.idFor(reportReference);
    if (id == null || changes.isEmpty) return;
    await Slot5Api.put('/reports/$id/evidence-access', {
      'changes': [
        for (final MapEntry<String, bool> e in changes.entries)
          {'officer_id': e.key, 'can_open': e.value},
      ],
    });
  }
}

/// The source the app uses: the backend when the app is started with
/// SLOT5_API_URL, otherwise the sample.
final EvidenceAccessSource evidenceAccessSource = slot6IsLive
    ? HttpEvidenceAccessSource()
    : const SampleEvidenceAccessSource();
