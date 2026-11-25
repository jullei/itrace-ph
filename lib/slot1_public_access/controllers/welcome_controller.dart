import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';

/// Handles the three actions on the Welcome screen.
class WelcomeController {
  WelcomeController(this._navigator);

  final NavigatorState _navigator;
  bool _isNavigating = false;

  Future<void> logIn() => _open(AppRoutes.accountType);

  Future<void> createAccount() => _open(AppRoutes.register);

  Future<void> exploreAsGuest() => _open(AppRoutes.publicDashboard);

  /// Ignores extra taps until the user returns to Welcome.
  Future<void> _open(String route) async {
    if (_isNavigating) return;

    _isNavigating = true;
    await _navigator.pushNamed(route);
    _isNavigating = false;
  }
}
