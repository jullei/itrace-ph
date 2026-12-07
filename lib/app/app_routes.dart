/// All route names live here so they are never typed by hand in views.
abstract final class AppRoutes {
  // Slot 1: landing, public dashboard, log in and registration.
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String publicDashboard = '/public-dashboard';

  /// The Explore page opens on one of its three tabs.
  static const String scamAlerts = '/scam-alerts';
  static const String safetyTips = '/safety-tips';
  static const String about = '/about';

  /// The public Guide page (Get started · File a report).
  static const String publicGuide = '/guide';

  /// One log-in page for every role.
  static const String login = '/login';
  static const String loginLocked = '/login/locked';
  static const String accountSuspended = '/login/suspended';
  static const String forgotPassword = '/forgot-password';
  static const String forgotPasswordCode = '/forgot-password/code';
  static const String resetPassword = '/forgot-password/new-password';
  static const String passwordUpdated = '/forgot-password/done';
  static const String register = '/register';
  static const String registerVerify = '/register/verify';
  static const String accountCreated = '/register/done';
  static const String registrationRestricted = '/register/restricted';

  // Slot 4: where each role lands after logging in.
  static const String reportingUserDashboard = '/reporting-user-dashboard';
  static const String adminDashboard = '/admin-dashboard';
  static const String reportingGuide = '/reporting-guide';

  // Slot 2: Report an Incident (3-step flow, success and failure screens).
  static const String reportIncident = '/report-incident';
  // Slot 3: Reporting User report tracking.
  static const String myReports = '/my-reports';
  static const String profileSettings = '/profile-settings';
  static const String reportTimeline = '/report-timeline';
  static const String reportForm = '/report-form';
  static const String notificationDetail = '/notification-detail';
  static const String addMoreEvidence = '/add-more-evidence';
  static const String evidenceList = '/evidence-list';
  static const String reportOutcome = '/report-outcome';
  static const String reporterNotifications = '/reporter-notifications';

  // Slot 5.
  static const String personnelDashboard = '/personnel-dashboard';
  static const String personnelNotifications = '/personnel-notifications';
  static const String incidentReports = '/incident-reports';
  static const String reportDetail = '/report-detail';
  static const String evidenceReview = '/evidence-review';
  static const String requestInformation = '/request-information';
  static const String rejectReport = '/reject-report';
  static const String verifyReport = '/verify-report';
  static const String incidentManagement = '/incident-management';
  static const String assignIncident = '/assign-incident';
  static const String resolveIncident = '/resolve-incident';
  static const String internalNotes = '/internal-notes';
  static const String progressMonitoring = '/progress-monitoring';
  static const String incidentHistory = '/incident-history';
  static const String incidentRecords = '/incident-records';
  static const String personnelAccess = '/personnel-access';

  // Slot 6.
  static const String relatedIncidents = '/related-incidents';
  static const String compareReports = '/compare-reports';
  static const String caseDetails = '/case-details';
  static const String addReport = '/add-report';
  static const String reportAccess = '/report-access';
  static const String accessDenied = '/access-denied';
  static const String evidenceAccess = '/evidence-access';
}
