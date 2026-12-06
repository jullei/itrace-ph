/// A screen that is not implemented yet, and why it has no real page.
///
/// The router shows these with the generic RoutePlaceholder. Keeping them
/// here means the placeholder text is not scattered through the router, and
/// a finished screen only needs its route changed.
class PlaceholderPage {
  const PlaceholderPage(this.title, {required this.reason});

  /// Shown in the placeholder's app bar.
  final String title;

  /// For developers: what is missing. Not shown on screen.
  final String reason;
}

/// Every placeholder the app can show.
abstract final class PlaceholderPages {
  // Screens that are not built yet.
  static const adminDashboard = PlaceholderPage(
    'Admin Dashboard',
    reason: 'Slot 4 is not built yet.',
  );
  static const requestInformation = PlaceholderPage(
    'Request Additional Information',
    reason: 'No Figma design yet.',
  );
  static const rejectReport = PlaceholderPage(
    'Reject Report',
    reason: 'No Figma design yet.',
  );
  static const assignIncident = PlaceholderPage(
    'Assign Incident',
    reason: 'No Figma design yet.',
  );
  static const resolveIncident = PlaceholderPage(
    'Resolve Incident',
    reason: 'No Figma design yet.',
  );
  static const addReport = PlaceholderPage(
    'Add Report',
    reason: 'Reporting-user screens are not built yet.',
  );
  static const reportingGuide = PlaceholderPage(
    'Reporting Guide',
    reason: 'The Reporting User guide (Slot 4) is not built yet.',
  );
  static const profileSettings = PlaceholderPage(
    'Profile & Settings',
    reason: 'Profile and Settings (Slot 4) is not built yet.',
  );
  static const reportForm = PlaceholderPage(
    'Submit Incident Report',
    reason: 'The report form (Slot 2) is not built yet.',
  );
  static const myReports = PlaceholderPage(
    'My Reports',
    reason: 'My Reports (Slot 3) is not built yet.',
  );
  static const statusTimeline = PlaceholderPage(
    'Status Timeline',
    reason: 'The Status Timeline (Slot 3) is not built yet.',
  );
  static const reportingNotifications = PlaceholderPage(
    'Notifications',
    reason: 'The Reporting User notifications (Slot 3) are not built yet.',
  );

  // Real screens, shown as placeholders when their data source has nothing
  // for the requested reference.
  static const reportDetail = PlaceholderPage(
    'Report Detail',
    reason: 'No details for this report.',
  );
  static const evidenceReview = PlaceholderPage(
    'Evidence Review',
    reason: 'No details for this report.',
  );
  static const verifyReport = PlaceholderPage(
    'Verify Report',
    reason: 'No details for this report.',
  );
  static const incidentManagement = PlaceholderPage(
    'Incident Management',
    reason: 'No details for this incident.',
  );
  static const internalNotes = PlaceholderPage(
    'Internal Notes',
    reason: 'No details for this incident.',
  );
  static const progressMonitoring = PlaceholderPage(
    'Progress Monitoring',
    reason: 'No progress events for this incident.',
  );
  static const incidentHistory = PlaceholderPage(
    'Incident History',
    reason: 'No events for this incident.',
  );
  static const compareReports = PlaceholderPage(
    'Compare Reports',
    reason: 'No comparison for this suggestion.',
  );
  static const reportAccess = PlaceholderPage(
    'Report Details',
    reason: 'No details for this report.',
  );
  static const evidenceAccess = PlaceholderPage(
    'Manage Evidence & Access',
    reason: 'No evidence for this report.',
  );
}
