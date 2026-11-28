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
import '../slot5_incident_management/services/incident_record_source.dart';
import '../slot5_incident_management/services/incident_report_source.dart';
import '../slot5_incident_management/views/evidence_review_view.dart';
import '../slot5_incident_management/views/incident_history_view.dart';
import '../slot5_incident_management/views/incident_management_view.dart';
import '../slot5_incident_management/views/incident_records_view.dart';
import '../slot5_incident_management/views/incident_reports_view.dart';
import '../slot5_incident_management/views/internal_notes_view.dart';
import '../slot5_incident_management/views/personnel_dashboard_view.dart';
import '../slot5_incident_management/views/progress_monitoring_view.dart';
import '../slot5_incident_management/views/report_detail_view.dart';
import '../slot5_incident_management/views/personnel_access_view.dart';
import '../slot5_incident_management/views/personnel_notifications_view.dart';
import '../slot5_incident_management/views/verify_report_view.dart';
import '../slot6_access_control_connection_detection/models/evidence_access.dart';
import '../slot6_access_control_connection_detection/models/report_access.dart';
import '../slot6_access_control_connection_detection/models/report_comparison.dart';
import '../slot6_access_control_connection_detection/views/case_details_view.dart';
import '../slot6_access_control_connection_detection/views/compare_reports_view.dart';
import '../slot6_access_control_connection_detection/services/evidence_access_source.dart';
import '../slot6_access_control_connection_detection/services/incident_case_source.dart';
import '../slot6_access_control_connection_detection/services/related_incidents_source.dart';
import '../slot6_access_control_connection_detection/services/report_access_source.dart';
import '../slot6_access_control_connection_detection/views/access_denied_view.dart';
import '../slot6_access_control_connection_detection/views/evidence_access_view.dart';
import '../slot6_access_control_connection_detection/views/related_incidents_view.dart';
import '../slot6_access_control_connection_detection/views/report_access_view.dart';
import 'app_routes.dart';
import 'placeholder_pages.dart';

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
          _placeholder(PlaceholderPages.reportingUserLogin),
          settings,
        );
      // Figma 5.11 — Personnel Notifications.
      case AppRoutes.personnelNotifications:
        return _page(const PersonnelNotificationsView(), settings);
      case AppRoutes.requestInformation:
        return _page(
          _placeholder(PlaceholderPages.requestInformation),
          settings,
        );
      case AppRoutes.rejectReport:
        return _page(_placeholder(PlaceholderPages.rejectReport), settings);
      case AppRoutes.assignIncident:
        return _page(_placeholder(PlaceholderPages.assignIncident), settings);
      case AppRoutes.resolveIncident:
        return _page(_placeholder(PlaceholderPages.resolveIncident), settings);
      case AppRoutes.incidentHistory:
        return _page(_incidentHistory(settings.arguments), settings);
      // Slot 6. Comparison data exists only for ITP-2026-0098; the other
      // suggestions keep a placeholder.
      case AppRoutes.compareReports:
        return _page(_compareReports(settings.arguments), settings);
      // The only sample case, opened after a link is confirmed.
      case AppRoutes.caseDetails:
        return _page(
          CaseDetailsView(incidentCase: incidentCaseSource.find('CASE-021')!),
          settings,
        );
      case AppRoutes.addReport:
        return _page(_placeholder(PlaceholderPages.addReport), settings);
      case AppRoutes.reportAccess:
        return _page(_reportAccess(settings.arguments), settings);
      case AppRoutes.evidenceAccess:
        return _page(_evidenceAccess(settings.arguments), settings);
      // Figma 5.12 — Personnel Access (account, role, permissions, logout).
      case AppRoutes.personnelAccess:
        return _page(const PersonnelAccessView(), settings);
      // Route only: no screen links here. A server refusing access would.
      case AppRoutes.accessDenied:
        return _page(const AccessDeniedView(), settings);
      case AppRoutes.register:
        return _page(_placeholder(PlaceholderPages.register), settings);
      case AppRoutes.reportingGuide:
        return _page(_placeholder(PlaceholderPages.reportingGuide), settings);

      default:
        return _page(
          const Scaffold(body: ErrorView(message: 'Page not found.')),
          settings,
        );
    }
  }

  /// Reports without sample details keep a placeholder.
  static Widget _reportDetail(Object? reference) {
    final ReportDetails? details = reference is String
        ? incidentReportSource.findDetails(reference)
        : null;
    return details == null
        ? _placeholder(PlaceholderPages.reportDetail)
        : ReportDetailView(details: details);
  }

  static Widget _evidenceReview(Object? reference) {
    final ReportDetails? details = reference is String
        ? incidentReportSource.findDetails(reference)
        : null;
    return details == null
        ? _placeholder(PlaceholderPages.evidenceReview)
        : EvidenceReviewView(details: details);
  }

  static Widget _verifyReport(Object? reference) {
    final ReportDetails? details = reference is String
        ? incidentReportSource.findDetails(reference)
        : null;
    return details == null
        ? _placeholder(PlaceholderPages.verifyReport)
        : VerifyReportView(details: details);
  }

  /// Records without sample details, and 5.5's Proceed, keep a placeholder.
  static Widget _incidentManagement(Object? incidentNumber) {
    final IncidentDetails? details = incidentNumber is String
        ? incidentRecordSource.findDetails(incidentNumber)
        : null;
    return details == null
        ? _placeholder(PlaceholderPages.incidentManagement)
        : IncidentManagementView(details: details);
  }

  static Widget _internalNotes(Object? incidentNumber) {
    return incidentNumber is String &&
            incidentRecordSource.findDetails(incidentNumber) != null
        ? const InternalNotesView()
        : _placeholder(PlaceholderPages.internalNotes);
  }

  /// Only incidents with a sample timeline get the real screen.
  static Widget _progressMonitoring(Object? incidentNumber) {
    final List<ProgressEvent>? events = incidentNumber is String
        ? incidentRecordSource.findEvents(incidentNumber)
        : null;
    return events == null
        ? _placeholder(PlaceholderPages.progressMonitoring)
        : ProgressMonitoringView(
            incidentNumber: incidentNumber! as String,
            events: events,
          );
  }

  /// Only incidents with a sample event log get the real screen. 5.3 passes
  /// no incident, so it keeps the placeholder.
  static Widget _incidentHistory(Object? incidentNumber) {
    final List<ProgressEvent>? events = incidentNumber is String
        ? incidentRecordSource.findEvents(incidentNumber)
        : null;
    return events == null
        ? _placeholder(PlaceholderPages.incidentHistory)
        : IncidentHistoryView(
            incidentNumber: incidentNumber! as String,
            events: events,
          );
  }

  /// Only suggestions with sample comparison data get the real screen.
  static Widget _compareReports(Object? matchReference) {
    final ReportComparison? comparison = matchReference is String
        ? relatedIncidentsSource.findComparison(matchReference)
        : null;
    return comparison == null
        ? _placeholder(PlaceholderPages.compareReports)
        : CompareReportsView(comparison: comparison);
  }

  /// Figma 6.7 or 6.8 for reports with details; others keep a placeholder.
  static Widget _reportAccess(Object? reference) {
    final ReportAccess? report = reference is String
        ? reportAccessSource.find(reference)
        : null;
    return report == null
        ? _placeholder(PlaceholderPages.reportAccess)
        : ReportAccessView(report: report);
  }

  /// Figma 6.10. Without a reference, as from the dashboard row, it shows
  /// the source's default report.
  static Widget _evidenceAccess(Object? reference) {
    final EvidenceAccess? access = evidenceAccessSource.find(
      reference is String ? reference : evidenceAccessSource.defaultReference,
    );
    return access == null
        ? _placeholder(PlaceholderPages.evidenceAccess)
        : EvidenceAccessView(access: access);
  }

  static Widget _placeholder(PlaceholderPage page) =>
      RoutePlaceholder(title: page.title);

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
