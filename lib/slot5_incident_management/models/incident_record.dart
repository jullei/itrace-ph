import 'incident_report.dart';

/// A report that became an incident, with its own INC- number.
class IncidentRecord {
  const IncidentRecord({required this.incidentNumber, required this.report});

  final String incidentNumber;
  final IncidentReport report;

  /// Searches only the INC- number, ITP- number and title.
  bool matchesSearch(String query) {
    final String text = query.trim().toLowerCase();
    return [
      incidentNumber,
      report.reference,
      report.title,
    ].any((field) => field.toLowerCase().contains(text));
  }
}
