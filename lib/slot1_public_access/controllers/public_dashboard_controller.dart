import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../models/sample_scam_alerts.dart';
import '../models/scam_alert.dart';

/// Provides the dashboard's content and handles its actions.
class PublicDashboardController {
  PublicDashboardController(NavigatorState navigator)
    : _pages = PageOpener(navigator);

  final PageOpener _pages;

  static const int _latestAlertCount = 2;

  /// Static sample data until the backend exists.
  List<ScamAlert> get latestAlerts =>
      sampleScamAlerts.take(_latestAlertCount).toList();

  Future<void> logIn() => _pages.open(AppRoutes.accountType);

  /// Guests must log in before they can report an incident.
  Future<void> reportNow() => _pages.open(AppRoutes.accountType);

  Future<void> openScamAlerts() => _pages.open(AppRoutes.scamAlerts);

  Future<void> openSafetyTips() => _pages.open(AppRoutes.safetyTips);

  Future<void> openAbout() => _pages.open(AppRoutes.about);

  Future<void> openGuide() => _pages.open(AppRoutes.reportingGuide);
}
