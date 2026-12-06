import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../models/scam_alert.dart';
import '../services/scam_alert_source.dart';
import 'public_navigation.dart';

/// Provides the Guest Home content and handles its actions (Figma 1.1.3).
class PublicDashboardController {
  PublicDashboardController(
    NavigatorState navigator, {
    this._source = scamAlertSource,
  }) : _navigation = PublicNavigation(navigator);

  final ScamAlertSource _source;
  final PublicNavigation _navigation;

  static const int _latestAlertCount = 2;

  /// The most recently updated alerts. Static sample data until the backend
  /// exists.
  List<ScamAlert> get latestAlerts {
    final List<ScamAlert> alerts = [..._source.alerts]
      ..sort((a, b) => a.recency.compareTo(b.recency));
    return alerts.take(_latestAlertCount).toList();
  }

  Future<void> logIn() => _navigation.logIn();

  /// Guests must log in before they can report or track an incident.
  Future<void> reportNow() => _navigation.logIn();

  Future<void> trackReport() => _navigation.logIn();

  Future<void> openScamAlerts() => _navigation.open(AppRoutes.scamAlerts);

  Future<void> openSafetyTips() => _navigation.open(AppRoutes.safetyTips);

  Future<void> openAbout() => _navigation.open(AppRoutes.about);

  Future<void> openGuide() => _navigation.open(AppRoutes.publicGuide);
}
