import 'package:flutter/material.dart';

import '../shared/widgets/error_view.dart';
import '../shared/widgets/route_placeholder.dart';
import '../slot1_public_access/views/about_view.dart';
import '../slot1_public_access/views/account_type_view.dart';
import '../slot1_public_access/views/personnel_login_view.dart';
import '../slot1_public_access/views/public_dashboard_view.dart';
import '../slot1_public_access/views/safety_tips_view.dart';
import '../slot1_public_access/views/scam_alerts_view.dart';
import '../slot1_public_access/views/splash_view.dart';
import '../slot1_public_access/views/welcome_view.dart';
import '../slot5_incident_management/models/incident_details.dart';
import '../slot5_incident_management/models/progress_event.dart';
import '../slot5_incident_management/models/report_details.dart';
import '../slot5_incident_management/models/sample_incident_details.dart';
import '../slot5_incident_management/models/sample_progress_events.dart';
import '../slot5_incident_management/models/sample_report_details.dart';
import '../slot5_incident_management/views/evidence_review_view.dart';
import '../slot5_incident_management/views/incident_history_view.dart';
import '../slot5_incident_management/views/incident_management_view.dart';
import '../slot5_incident_management/views/incident_records_view.dart';
import '../slot5_incident_management/views/incident_reports_view.dart';
import '../slot5_incident_management/views/internal_notes_view.dart';
import '../slot5_incident_management/views/personnel_dashboard_view.dart';
import '../slot5_incident_management/views/progress_monitoring_view.dart';
import '../slot5_incident_management/views/report_detail_view.dart';
import '../slot5_incident_management/views/verify_report_view.dart';
import '../slot6_access_control_connection_detection/models/evidence_access.dart';
import '../slot6_access_control_connection_detection/models/report_access.dart';
import '../slot6_access_control_connection_detection/models/sample_evidence_access.dart';
import '../slot6_access_control_connection_detection/models/report_comparison.dart';
import '../slot6_access_control_connection_detection/models/sample_incident_cases.dart';
import '../slot6_access_control_connection_detection/models/sample_report_comparisons.dart';
import '../slot6_access_control_connection_detection/views/case_details_view.dart';
import '../slot6_access_control_connection_detection/views/compare_reports_view.dart';
import '../slot6_access_control_connection_detection/services/evidence_access_source.dart';
import '../slot6_access_control_connection_detection/services/report_access_source.dart';
import '../slot6_access_control_connection_detection/views/access_denied_view.dart';
import '../slot6_access_control_connection_detection/views/evidence_access_view.dart';
import '../slot6_access_control_connection_detection/views/related_incidents_view.dart';
import '../slot6_access_control_connection_detection/views/report_access_view.dart';
import 'app_routes.dart';

/// Decides which screen to show for each route name.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _page(const SplashView(), settings);
      case AppRoutes.welcome:
        return _page(const WelcomeView(), settings);
      case AppRoutes.publicDashboard:
        return _page(const PublicDashboardView(), settings);
      case AppRoutes.scamAlerts:
        return _page(const ScamAlertsView(), settings);
      case AppRoutes.safetyTips:
        return _page(const SafetyTipsView(), settings);
      case AppRoutes.about:
        return _page(const AboutView(), settings);
      case AppRoutes.accountType:
        return _page(const AccountTypeView(), settings);
      case AppRoutes.authorizedPersonnelLogin:
        return _page(const PersonnelLoginView(), settings);

      // TEMPORARY: these open without any login check. They must be protected
      // by real authentication before release.
      case AppRoutes.personnelDashboard:
        return _page(const PersonnelDashboardView(), settings);
      case AppRoutes.incidentReports:
        return _page(const IncidentReportsView(), settings);
      case AppRoutes.incidentRecords:
        return _page(const IncidentRecordsView(), settings);
      case AppRoutes.reportDetail:
        return _page(_reportDetail(settings.arguments), settings);
      case AppRoutes.evidenceReview:
        return _page(_evidenceReview(settings.arguments), settings);
      case AppRoutes.verifyReport:
        return _page(_verifyReport(settings.arguments), settings);
      case AppRoutes.incidentManagement:
        return _page(_incidentManagement(settings.arguments), settings);
      case AppRoutes.internalNotes:
        return _page(_internalNotes(settings.arguments), settings);
      case AppRoutes.progressMonitoring:
        return _page(_progressMonitoring(settings.arguments), settings);
      case AppRoutes.relatedIncidents:
        return _page(const RelatedIncidentsView(), settings);

      // TODO: Replace these placeholders with the real screens.
      case AppRoutes.reportingUserLogin:
        return _page(
          const RoutePlaceholder(title: 'Reporting User Login'),
          settings,
        );
      // Personnel placeholders. These are not protected either.
      case AppRoutes.personnelNotifications:
        return _page(const RoutePlaceholder(title: 'Notifications'), settings);
      case AppRoutes.requestInformation:
        return _page(
          const RoutePlaceholder(title: 'Request Additional Information'),
          settings,
        );
      case AppRoutes.rejectReport:
        return _page(const RoutePlaceholder(title: 'Reject Report'), settings);
      case AppRoutes.assignIncident:
        return _page(
          const RoutePlaceholder(title: 'Assign Incident'),
          settings,
        );
      case AppRoutes.resolveIncident:
        return _page(
          const RoutePlaceholder(title: 'Resolve Incident'),
          settings,
        );
      case AppRoutes.incidentHistory:
        return _page(_incidentHistory(settings.arguments), settings);
      // Slot 6. Comparison data exists only for ITP-2026-0098; the other
      // suggestions keep a placeholder.
      case AppRoutes.compareReports:
        return _page(_compareReports(settings.arguments), settings);
      // The only sample case, opened after a link is confirmed.
      case AppRoutes.caseDetails:
        return _page(
          CaseDetailsView(incidentCase: sampleIncidentCases['CASE-021']!),
          settings,
        );
      case AppRoutes.addReport:
        return _page(const RoutePlaceholder(title: 'Add Report'), settings);
      case AppRoutes.reportAccess:
        return _page(_reportAccess(settings.arguments), settings);
      case AppRoutes.evidenceAccess:
        return _page(_evidenceAccess(settings.arguments), settings);
      // Route only: no screen links here. A server refusing access would.
      case AppRoutes.accessDenied:
        return _page(const AccessDeniedView(), settings);
      case AppRoutes.register:
        return _page(const RoutePlaceholder(title: 'Registration'), settings);
      case AppRoutes.reportingGuide:
        return _page(
          const RoutePlaceholder(title: 'Reporting Guide'),
          settings,
        );

      default:
        return _page(
          const Scaffold(body: ErrorView(message: 'Page not found.')),
          settings,
        );
    }
  }

  /// Reports without sample details keep a placeholder.
  static Widget _reportDetail(Object? reference) {
    final ReportDetails? details = sampleReportDetails[reference];
    return details == null
        ? const RoutePlaceholder(title: 'Report Detail')
        : ReportDetailView(details: details);
  }

  static Widget _evidenceReview(Object? reference) {
    final ReportDetails? details = sampleReportDetails[reference];
    return details == null
        ? const RoutePlaceholder(title: 'Evidence Review')
        : EvidenceReviewView(details: details);
  }

  static Widget _verifyReport(Object? reference) {
    final ReportDetails? details = sampleReportDetails[reference];
    return details == null
        ? const RoutePlaceholder(title: 'Verify Report')
        : VerifyReportView(details: details);
  }

  /// Records without sample details, and 5.5's Proceed, keep a placeholder.
  static Widget _incidentManagement(Object? incidentNumber) {
    final IncidentDetails? details = sampleIncidentDetails[incidentNumber];
    return details == null
        ? const RoutePlaceholder(title: 'Incident Management')
        : IncidentManagementView(details: details);
  }

  static Widget _internalNotes(Object? incidentNumber) {
    return sampleIncidentDetails.containsKey(incidentNumber)
        ? const InternalNotesView()
        : const RoutePlaceholder(title: 'Internal Notes');
  }

  /// Only incidents with a sample timeline get the real screen.
  static Widget _progressMonitoring(Object? incidentNumber) {
    final List<ProgressEvent>? events = sampleProgressEvents[incidentNumber];
    return events == null
        ? const RoutePlaceholder(title: 'Progress Monitoring')
        : ProgressMonitoringView(
            incidentNumber: incidentNumber! as String,
            events: events,
          );
  }

  /// Only incidents with a sample event log get the real screen. 5.3 passes
  /// no incident, so it keeps the placeholder.
  static Widget _incidentHistory(Object? incidentNumber) {
    final List<ProgressEvent>? events = sampleProgressEvents[incidentNumber];
    return events == null
        ? const RoutePlaceholder(title: 'Incident History')
        : IncidentHistoryView(
            incidentNumber: incidentNumber! as String,
            events: events,
          );
  }

  /// Only suggestions with sample comparison data get the real screen.
  static Widget _compareReports(Object? matchReference) {
    final ReportComparison? comparison =
        sampleReportComparisons[matchReference];
    return comparison == null
        ? const RoutePlaceholder(title: 'Compare Reports')
        : CompareReportsView(comparison: comparison);
  }

  /// Figma 6.7 or 6.8 for reports with details; others keep a placeholder.
  static Widget _reportAccess(Object? reference) {
    final ReportAccess? report = reference is String
        ? reportAccessSource.find(reference)
        : null;
    return report == null
        ? const RoutePlaceholder(title: 'Report Details')
        : ReportAccessView(report: report);
  }

  /// Figma 6.10. Without a reference, as from the Access tab or the
  /// dashboard, it shows the sample report's evidence.
  static Widget _evidenceAccess(Object? reference) {
    final EvidenceAccess? access = evidenceAccessSource.find(
      reference is String ? reference : defaultEvidenceReference,
    );
    return access == null
        ? const RoutePlaceholder(title: 'Manage Evidence & Access')
        : EvidenceAccessView(access: access);
  }

  static MaterialPageRoute<dynamic> _page(
    Widget screen,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(
      builder: (_) => screen,
      settings: settings,
    );
  }
}
