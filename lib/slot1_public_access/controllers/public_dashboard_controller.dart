import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import 'public_navigation.dart';

/// Provides the Guest Home content and handles its actions (Figma 1.1.3).
class PublicDashboardController extends ChangeNotifier {
  PublicDashboardController(NavigatorState navigator)
    : _navigation = PublicNavigation(navigator);

  final PublicNavigation _navigation;

  Future<void> logIn() => _navigation.logIn();

  /// Guests must log in before they can report or track an incident.
  Future<void> reportNow() => _navigation.logIn();

  Future<void> trackReport() => _navigation.logIn();

  Future<void> openScamAlerts() => _navigation.open(AppRoutes.scamAlerts);

  Future<void> openSafetyTips() => _navigation.open(AppRoutes.safetyTips);

  Future<void> openAbout() => _navigation.open(AppRoutes.about);

  Future<void> openGuide() => _navigation.open(AppRoutes.publicGuide);
}
