import '../models/addable_report.dart';
import '../models/case_report.dart';
import '../models/incident_case.dart';
import 'api_client.dart';
import 'slot6_json.dart';

/// Finds Verified reports that can join a case, and adds one (Add Report).
///
/// The server decides what may be added: only a Verified report of the
/// officer's own city that is in no case yet. Everything else comes back as
/// unavailable and is shown greyed out.
class AddReportSource {
  const AddReportSource();

  /// Verified reports whose reference contains [query] (empty: the newest).
  Future<List<AddableReport>> search(String caseNumber, String query) async {
    final Map<String, dynamic> json = await Slot6Api.get(
      '/cases/$caseNumber/eligible',
      query: query.trim().isEmpty ? null : {'q': query.trim()},
    );
    return [
      for (final Object? e in (json['reports'] as List? ?? const []))
        if (e is Map<String, dynamic>) _report(e),
    ];
  }

  /// Adds [reference] to the case. Returns the updated case.
  Future<IncidentCase> add(String caseNumber, String reference) async {
    final Map<String, dynamic> json = await Slot6Api.post(
      '/cases/$caseNumber/reports',
      {'reference_no': reference},
    );
    return Slot6Json.incidentCase(json);
  }

  static AddableReport _report(Map<String, dynamic> e) {
    final DateTime d =
        DateTime.tryParse('${e['incident_at']}')?.toLocal() ??
        DateTime.fromMillisecondsSinceEpoch(0);
    final String? title = e['title'] is String && (e['title'] as String).isNotEmpty
        ? e['title'] as String
        : null;
    return AddableReport(
      reference: '${e['reference_no']}',
      title: title,
      city: '${e['city'] ?? ''}',
      dateLabel: '${CaseReport.months[d.month - 1]} ${d.day}',
      state: switch (e['state']) {
        'add' => AddableState.add,
        'in_case' => AddableState.inCase,
        _ => AddableState.unavailable,
      },
      otherCaseNumber: e['case_no'] is String ? e['case_no'] as String : null,
    );
  }
}
