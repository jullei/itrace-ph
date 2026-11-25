import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';

/// Handles the Authorized Personnel login screen.
///
/// NOT REAL AUTHENTICATION. This is temporary frontend-only behavior: the
/// typed email and password are never read, checked, saved or sent.
class PersonnelLoginController extends ChangeNotifier {
  PersonnelLoginController(this._navigator) : _pages = PageOpener(_navigator);

  final NavigatorState _navigator;
  final PageOpener _pages;

  bool _isPasswordVisible = false;
  bool _isRemembered = false;
  bool _hasSwitched = false;

  bool get isPasswordVisible => _isPasswordVisible;

  /// Only changes the checkbox. Nothing is saved yet.
  bool get isRemembered => _isRemembered;

  void togglePassword() {
    _isPasswordVisible = !_isPasswordVisible;
    notifyListeners();
  }

  void toggleRemembered() {
    _isRemembered = !_isRemembered;
    notifyListeners();
  }

  void goBack() => _navigator.maybePop();

  /// Replaces this page, so back still returns to the account type screen.
  void switchToReportingUser() {
    if (_hasSwitched) return;

    _hasSwitched = true;
    _navigator.pushReplacementNamed(AppRoutes.reportingUserLogin);
  }

  /// TEMPORARY: opens the dashboard placeholder WITHOUT checking anything.
  ///
  /// Replace this with real authentication before release. Until then, anyone
  /// can open the personnel pages.
  Future<void> logIn() => _pages.open(AppRoutes.personnelDashboard);
}
