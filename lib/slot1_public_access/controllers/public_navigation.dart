import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';

/// The guest bottom navigation: Home, Explore, Guide and Log in.
///
/// Explore and Guide replace each other, so moving between tabs does not
/// pile up pages. Home returns to the dashboard already open below.
class PublicNavigation {
  PublicNavigation(this._navigator) : _pages = PageOpener(_navigator);

  final NavigatorState _navigator;
  final PageOpener _pages;
  bool _isSwitching = false;

  void home() {
    _navigator.popUntil(
      (route) =>
          route.settings.name == AppRoutes.publicDashboard || route.isFirst,
    );
  }

  /// From Guide: replaces the Guide page with Explore.
  void switchToExplore() => _switchTo(AppRoutes.scamAlerts);

  /// From Explore: replaces the Explore page with Guide.
  void switchToGuide() => _switchTo(AppRoutes.publicGuide);

  Future<void> logIn() => _pages.open(AppRoutes.login);

  /// Opens [route] on top of the current page, once.
  Future<void> open(String route) => _pages.open(route);

  void _switchTo(String route) {
    if (_isSwitching) return;
    _isSwitching = true;
    _navigator.pushReplacementNamed(route);
  }
}
