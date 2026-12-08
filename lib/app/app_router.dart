import 'package:flutter/material.dart';

import '../shared/constants/app_motion.dart';
import '../shared/models/report_form_request.dart';
import '../shared/widgets/error_view.dart';
import '../shared/widgets/route_placeholder.dart';
import '../slot1_public_access/models/account.dart';
import '../slot1_public_access/models/explore_tab.dart';
import '../slot1_public_access/views/account_status_views.dart';
import '../slot1_public_access/views/explore_view.dart';
import '../slot1_public_access/views/forgot_password_views.dart';
import '../slot1_public_access/views/guide_view.dart';
import '../slot1_public_access/views/login_view.dart';
import '../slot1_public_access/views/public_dashboard_view.dart';
import '../slot1_public_access/views/register_view.dart';
import '../slot1_public_access/views/splash_view.dart';
import '../slot1_public_access/views/verification_view.dart';
import '../slot1_public_access/views/welcome_view.dart';
import '../slot2_incident_reporting/views/report_flow_view.dart';
import '../slot3_report_tracking/views/add_more_evidence_view.dart';
import '../slot3_report_tracking/views/evidence_list_view.dart';
import '../slot3_report_tracking/views/my_reports_view.dart';
import '../slot3_report_tracking/views/notification_detail_view.dart';
import '../slot3_report_tracking/views/report_outcome_view.dart';
import '../slot3_report_tracking/views/reporter_notifications_view.dart';
import '../slot3_report_tracking/views/status_timeline_view.dart';
import '../slot4_dashboards_reporting_guide_settings/models/admin_models.dart';
import '../slot4_dashboards_reporting_guide_settings/models/reporting_profile.dart';
import '../slot4_dashboards_reporting_guide_settings/views/admin/admin_dashboard_view.dart';
import '../slot4_dashboards_reporting_guide_settings/views/admin/officer_and_account_views.dart';
import '../slot4_dashboards_reporting_guide_settings/views/admin/second_screening_views.dart';
import '../slot4_dashboards_reporting_guide_settings/views/admin/user_management_views.dart';
import '../slot4_dashboards_reporting_guide_settings/views/change_password_view.dart';
import '../slot4_dashboards_reporting_guide_settings/views/personal_information_view.dart';
import '../slot4_dashboards_reporting_guide_settings/views/profile_settings_view.dart';
import '../slot4_dashboards_reporting_guide_settings/views/reporting_guide_view.dart';
import '../slot4_dashboards_reporting_guide_settings/views/reporting_user_dashboard_view.dart';
import '../slot4_dashboards_reporting_guide_settings/views/session_expired_view.dart';
import '../slot5_incident_management/models/incident_details.dart';
import '../slot5_incident_management/models/incident_record.dart';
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
import '../slot5_incident_management/views/record_details_view.dart';
import '../slot5_incident_management/views/report_detail_view.dart';
import '../slot5_incident_management/views/personnel_access_view.dart';
import '../slot5_incident_management/views/personnel_notifications_view.dart';
import '../slot5_incident_management/views/verify_report_view.dart';
import '../slot5_incident_management/views/widgets/refresh_gate.dart';
import '../slot6_access_control_connection_detection/models/evidence_access.dart';
import '../slot6_access_control_connection_detection/models/incident_case.dart';
import '../slot6_access_control_connection_detection/models/report_access.dart';
import '../slot6_access_control_connection_detection/models/report_comparison.dart';
import '../slot6_access_control_connection_detection/services/slot6_live.dart';
import '../slot6_access_control_connection_detection/views/add_report_view.dart';
import '../slot6_access_control_connection_detection/views/case_details_view.dart';
import '../slot6_access_control_connection_detection/views/search_reports_view.dart';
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
        // Splash fades into Welcome.
        return _fadePage(const WelcomeView(), settings);
      // Guest tabs (Home, Explore, Guide): switched in place, see _tabPage.
      case AppRoutes.publicDashboard:
        return _tabPage(const PublicDashboardView(), settings);
      case AppRoutes.scamAlerts:
        return _tabPage(const ExploreView(), settings);
      case AppRoutes.safetyTips:
        return _tabPage(
          const ExploreView(initialTab: ExploreTab.safetyTips),
          settings,
        );
      case AppRoutes.about:
        return _tabPage(
          const ExploreView(initialTab: ExploreTab.about),
          settings,
        );
      case AppRoutes.publicGuide:
        return _tabPage(const GuideView(), settings);

      // Slot 1 log in and registration. PROTOTYPE: checked against sample
      // accounts in memory (see the README).
      case AppRoutes.login:
        return _page(
          LoginView(sessionExpired: settings.arguments == true),
          settings,
        );
      case AppRoutes.loginLocked:
        return _page(
          LoginLockedView(
            until: settings.arguments is DateTime
                ? settings.arguments as DateTime
                : null,
          ),
          settings,
        );
      case AppRoutes.accountSuspended:
        return _page(const AccountSuspendedView(), settings);
      case AppRoutes.forgotPassword:
        return _page(const ForgotPasswordView(), settings);
      case AppRoutes.forgotPasswordCode:
        return _page(
          VerificationView.passwordReset(email: _text(settings.arguments)),
          settings,
        );
      case AppRoutes.resetPassword:
        return _page(
          ResetPasswordView(email: _text(settings.arguments)),
          settings,
        );
      case AppRoutes.passwordUpdated:
        return _page(const PasswordUpdatedView(), settings);
      case AppRoutes.register:
        return _page(const RegisterView(), settings);
      case AppRoutes.registerVerify:
        return _page(_registerVerify(settings.arguments), settings);
      case AppRoutes.accountCreated:
        return _page(const AccountCreatedView(), settings);
      case AppRoutes.registrationRestricted:
        return _page(
          RegistrationRestrictedView(reason: _text(settings.arguments)),
          settings,
        );

      // Older Slot 3 route names, kept for links that still use them.
      case AppRoutes.statusTimeline:
        return _page(_placeholder(PlaceholderPages.statusTimeline), settings);
      case AppRoutes.reportingNotifications:
        return _page(
          _placeholder(PlaceholderPages.reportingNotifications),
          settings,
        );

      // Slot 4, Reporting User.
      case AppRoutes.reportingUserDashboard:
        return _tabPage(
          ReportingUserDashboardView(
            profile: settings.arguments is AccountProfile
                ? settings.arguments as AccountProfile
                : null,
          ),
          settings,
        );
      case AppRoutes.profileSettings:
        return _tabPage(const ProfileSettingsView(), settings);
      case AppRoutes.personalInformation:
        return _page(
          PersonalInformationView(
            profile: settings.arguments is ReportingProfile
                ? settings.arguments as ReportingProfile
                : null,
          ),
          settings,
        );
      case AppRoutes.changePassword:
        return _page(
          ChangePasswordView(email: _text(settings.arguments)),
          settings,
        );
      case AppRoutes.sessionExpired:
        return _page(const SessionExpiredView(), settings);
      case AppRoutes.signedInExplore:
        return _page(const ExploreView(signedIn: true), settings);

      // Slot 4, Admin (Figma 4.23–4.43). The Admin functions check the
      // signed-in Admin on the server; without one, the screens show
      // Session expired.
      case AppRoutes.adminDashboard:
        return _tabPage(const AdminDashboardView(), settings);
      case AppRoutes.adminScreening:
        return _tabPage(const SecondScreeningView(), settings);
      case AppRoutes.adminScreeningDetails:
        return _page(
          ScreeningDetailsView(screeningId: _text(settings.arguments)),
          settings,
        );
      case AppRoutes.adminReportVerified:
        final Object? decision = settings.arguments;
        return _page(
          decision is ScreeningDecision
              ? ReportVerifiedView(decision: decision)
              : const SecondScreeningView(),
          settings,
        );
      case AppRoutes.adminUsers:
        return _tabPage(const UserManagementView(), settings);
      case AppRoutes.adminUserDetails:
        final Object? user = settings.arguments;
        return _page(
          user is ManagedUser
              ? UserDetailsView(user: user)
              : const UserManagementView(),
          settings,
        );
      case AppRoutes.adminOfficers:
        return _tabPage(const OfficerAccountsView(), settings);
      case AppRoutes.adminAddOfficer:
        return _page(const AddOfficerView(), settings);
      case AppRoutes.adminAccount:
        return _tabPage(const AdminAccountView(), settings);

      // TEMPORARY: these open without any login check. They must be protected
      // by real authentication before release.
      // Personnel tabs (Home, Reports, Records, Related, Access): switched
      // in place, see _tabPage. Screens opened from them slide in.
      case AppRoutes.personnelDashboard:
        return _tabPage(const PersonnelDashboardView(), settings);
      case AppRoutes.incidentReports:
        return _tabPage(const IncidentReportsView(), settings);
      case AppRoutes.incidentRecords:
        return _tabPage(const IncidentRecordsView(), settings);
      case AppRoutes.recordDetails:
        return _page(_recordDetails(settings.arguments), settings);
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
        return _tabPage(_relatedIncidents(settings.arguments), settings);

      // TODO: Replace these placeholders with the real screens.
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
      // Opened after a link is confirmed, with the case's number. The sample
      // has one case, CASE-021.
      case AppRoutes.caseDetails:
        return _page(_caseDetails(settings.arguments), settings);
      // Live only: the sample has no reports to add.
      case AppRoutes.addReport:
        return _page(_addReport(settings.arguments), settings);
      // Live only: searches the backend.
      case AppRoutes.searchReports:
        return _page(const SearchReportsView(), settings);
      case AppRoutes.reportAccess:
        return _page(_reportAccess(settings.arguments), settings);
      case AppRoutes.evidenceAccess:
        return _page(_evidenceAccess(settings.arguments), settings);
      // Figma 5.12 — Personnel Access (account, role, permissions, logout).
      case AppRoutes.personnelAccess:
        return _tabPage(const PersonnelAccessView(), settings);
      // Route only: no screen links here. A server refusing access would.
      case AppRoutes.accessDenied:
        return _page(const AccessDeniedView(), settings);
      // Slot 3: Reporting User report tracking.
      case AppRoutes.myReports:
        return _tabPage(const MyReportsView(), settings);
      case AppRoutes.reporterNotifications:
        return _page(const ReporterNotificationsView(), settings);
      case AppRoutes.reportTimeline:
        return _page(_reportTimeline(settings.arguments), settings);
      case AppRoutes.notificationDetail:
        return _page(_notificationDetail(settings.arguments), settings);
      case AppRoutes.addMoreEvidence:
        return _page(_addMoreEvidence(settings.arguments), settings);
      case AppRoutes.evidenceList:
        return _page(_evidenceList(settings.arguments), settings);
      case AppRoutes.reportOutcome:
        return _page(_reportOutcome(settings.arguments), settings);
      // Slot 2's form. The dashboard and the guide send a ReportFormRequest;
      // My Reports sends a draft's id.
      case AppRoutes.reportForm:
        return _page(
          ReportFlowView(request: _reportFormRequest(settings.arguments)),
          settings,
        );

      case AppRoutes.reportingGuide:
        return _tabPage(const ReportingGuideView(), settings);

      default:
        return _page(
          const Scaffold(body: ErrorView(message: 'Page not found.')),
          settings,
        );
    }
  }

  static ReportFormRequest? _reportFormRequest(Object? argument) =>
      switch (argument) {
        ReportFormRequest request => request,
        String draftId when draftId.isNotEmpty => ReportFormRequest(
          draftId: draftId,
        ),
        _ => null,
      };

  static Widget _reportTimeline(Object? argument) {
    if (argument is! String || argument.isEmpty) {
      return const Scaffold(
        body: ErrorView(
          message: 'A report ID is required to open its timeline.',
        ),
      );
    }
    return StatusTimelineView(reportId: argument);
  }

  static Widget _notificationDetail(Object? argument) {
    if (argument is! String || argument.isEmpty) {
      return const Scaffold(
        body: ErrorView(message: 'A notification ID is required.'),
      );
    }
    return NotificationDetailView(notificationId: argument);
  }

  static Widget _addMoreEvidence(Object? argument) {
    if (argument is! String || argument.isEmpty) {
      return const Scaffold(
        body: ErrorView(message: 'A report ID is required to add evidence.'),
      );
    }
    return AddMoreEvidenceView(reportId: argument);
  }

  static Widget _evidenceList(Object? argument) {
    if (argument is! String || argument.isEmpty) {
      return const Scaffold(
        body: ErrorView(message: 'A report ID is required to view evidence.'),
      );
    }
    return EvidenceListView(reportId: argument);
  }

  static Widget _reportOutcome(Object? argument) {
    if (argument is! String || argument.isEmpty) {
      return const Scaffold(
        body: ErrorView(
          message: 'A report ID is required to view its outcome.',
        ),
      );
    }
    return ReportOutcomeView(reportId: argument);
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

  /// Figma 5.20, opened from Incident Records with a record's INC- number.
  static Widget _recordDetails(Object? incidentNumber) {
    final IncidentRecord? record = incidentNumber is String
        ? incidentRecordSource.find(incidentNumber)
        : null;
    return record == null
        ? _placeholder(PlaceholderPages.recordDetails)
        : RecordDetailsView(record: record);
  }

  /// The earlier management screen, from the first wireframes. Incident
  /// Records no longer opens it: "Open record" shows Record Details (5.20).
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
  /// Figma 6.1. With live data it needs the report whose related incidents
  /// are shown: Slot 5's report page passes its reference. Opened from a tab
  /// with none, it says how to start.
  static Widget _relatedIncidents(Object? reference) {
    final RelatedIncidentsSource source = relatedIncidentsSource;
    if (source is! HttpRelatedIncidentsSource) {
      return const RelatedIncidentsView();
    }
    final String ref = reference is String ? reference : '';
    source.reference = ref;
    return RefreshGate(
      sources: [source],
      builder: (_) => RelatedIncidentsView(hasReport: ref.isNotEmpty),
    );
  }

  /// Figma 6.6. With live data the case is loaded first.
  static Widget _caseDetails(Object? arguments) {
    final String caseNumber = arguments is String ? arguments : 'CASE-021';
    final IncidentCaseSource source = incidentCaseSource;
    Widget build() {
      final IncidentCase? found = source.find(caseNumber);
      return found == null
          ? _placeholder(PlaceholderPages.addReport)
          : CaseDetailsView(incidentCase: found);
    }

    if (source is! HttpIncidentCaseSource) return build();
    return RefreshGate(
      sources: [CaseLoader(source, caseNumber)],
      builder: (_) => build(),
    );
  }

  static Widget _compareReports(Object? matchReference) {
    final ReportComparison? comparison = matchReference is String
        ? relatedIncidentsSource.findComparison(matchReference)
        : null;
    return comparison == null
        ? _placeholder(PlaceholderPages.compareReports)
        : CompareReportsView(comparison: comparison);
  }

  /// Add Report. It needs the backend, so the sample keeps the placeholder.
  static Widget _addReport(Object? caseNumber) {
    return slot6IsLive && caseNumber is String
        ? AddReportView(caseNumber: caseNumber)
        : _placeholder(PlaceholderPages.addReport);
  }

  /// Figma 6.7 or 6.8 for reports with details; others keep a placeholder.
  static Widget _reportAccess(Object? reference) {
    Widget build() {
      final ReportAccess? report = reference is String
          ? reportAccessSource.find(reference)
          : null;
      return report == null
          ? _placeholder(PlaceholderPages.reportAccess)
          : ReportAccessView(report: report);
    }

    final ReportAccessSource source = reportAccessSource;
    if (source is! HttpReportAccessSource) return build();
    source.reference = reference is String ? reference : '';
    return RefreshGate(sources: [source], builder: (_) => build());
  }

  /// Figma 6.10. Without a reference, as from the dashboard row, it shows
  /// the source's default report.
  static Widget _evidenceAccess(Object? reference) {
    Widget build() {
      final EvidenceAccess? access = evidenceAccessSource.find(
        reference is String ? reference : evidenceAccessSource.defaultReference,
      );
      return access == null
          ? _placeholder(PlaceholderPages.evidenceAccess)
          : EvidenceAccessView(access: access);
    }

    final EvidenceAccessSource source = evidenceAccessSource;
    if (source is! HttpEvidenceAccessSource) return build();
    source.reference = reference is String ? reference : '';
    return RefreshGate(sources: [source], builder: (_) => build());
  }

  /// The code screen needs the form's details; without them, the form.
  static Widget _registerVerify(Object? details) {
    return details is RegistrationDetails
        ? VerificationView.registration(details: details)
        : const RegisterView();
  }

  /// A text argument, or empty text when there is none.
  static String _text(Object? argument) => argument is String ? argument : '';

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

  static PageRouteBuilder<dynamic> _fadePage(
    Widget screen,
    RouteSettings settings,
  ) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: AppMotion.slow,
      reverseTransitionDuration: AppMotion.medium,
      pageBuilder: (context, animation, secondaryAnimation) => screen,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: AppMotion.curve),
            child: child,
          ),
    );
  }

  /// A bottom-bar tab or a home screen. Apps switch tabs in place: only the
  /// content changes, with a quick fade, and the bottom bar stays exactly
  /// where it is. A slide here made every tab look like the next slide of a
  /// presentation. No swipe-back either, as tabs are not a stack of pages.
  ///
  /// Every other screen (details, forms, Log in) uses [_page]: the phone's
  /// own slide, with swipe-back on iPhone.
  static PageRouteBuilder<dynamic> _tabPage(
    Widget screen,
    RouteSettings settings,
  ) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: AppMotion.fast,
      reverseTransitionDuration: AppMotion.fast,
      pageBuilder: (context, animation, secondaryAnimation) => screen,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
    );
  }
}
