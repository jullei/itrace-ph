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
import '../slot5_incident_management/views/incident_reports_view.dart';
import '../slot5_incident_management/views/personnel_dashboard_view.dart';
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

      // TODO: Replace these placeholders with the real screens.
      case AppRoutes.reportingUserLogin:
        return _page(
          const RoutePlaceholder(title: 'Reporting User Login'),
          settings,
        );
      // Personnel placeholders. These are not protected either.
      case AppRoutes.personnelNotifications:
        return _page(const RoutePlaceholder(title: 'Notifications'), settings);
      case AppRoutes.reportDetail:
        return _page(const RoutePlaceholder(title: 'Report Detail'), settings);
      case AppRoutes.incidentRecords:
        return _page(
          const RoutePlaceholder(title: 'Incident Records'),
          settings,
        );
      case AppRoutes.relatedIncidents:
        return _page(
          const RoutePlaceholder(title: 'Related Incidents'),
          settings,
        );
      case AppRoutes.evidenceAccess:
        return _page(
          const RoutePlaceholder(title: 'Manage Evidence & Access'),
          settings,
        );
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
