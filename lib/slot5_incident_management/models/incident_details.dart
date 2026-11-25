/// Extra information shown only on the Incident Management screen.
class IncidentDetails {
  const IncidentDetails({
    required this.incidentNumber,
    required this.subcategory,
    required this.tags,
    required this.assigneeName,
    required this.assigneeUnit,
    required this.assignedLabel,
    required this.assignmentStatus,
  });

  /// Matches the incident number of an IncidentRecord.
  final String incidentNumber;
  final String subcategory;

  /// Tags as text, for example "id-misuse, loan-app".
  final String tags;
  final String assigneeName;
  final String assigneeUnit;

  /// Assignment date as text, for example "Nov 19, 2026".
  final String assignedLabel;
  final String assignmentStatus;
}
