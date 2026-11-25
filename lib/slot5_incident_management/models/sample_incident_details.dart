import 'incident_details.dart';

/// STATIC SAMPLE DATA copied from Figma 5.6, for frontend demonstration only.
///
/// The person and assignment are not real. Figma gives details only for
/// INC-00122, so the other sample records have none.
const Map<String, IncidentDetails> sampleIncidentDetails = {
  'INC-00122': IncidentDetails(
    incidentNumber: 'INC-00122',
    subcategory: 'Loan app fraud',
    tags: 'id-misuse, loan-app',
    assigneeName: 'Insp. M. Villanueva',
    assigneeUnit: 'PNP Anti-Cybercrime Group',
    assignedLabel: 'Nov 19, 2026',
    assignmentStatus: 'Active',
  ),
};
