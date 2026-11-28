import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/services/personnel_auth_service.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/utils/page_opener.dart';

/// Handles the Authorized Personnel login screen.
///
/// NOT REAL AUTHENTICATION. This is temporary frontend-only behavior: the
/// typed email and password are never read, checked, saved or sent.
class PersonnelLoginController extends ChangeNotifier {
  PersonnelLoginController(
    this._navigator, {
    PersonnelSession? Function()? session,
    this._auth = personnelAuthService,
  }) : _pages = PageOpener(_navigator),
       _session = session ?? _noSession;

  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelAuthService _auth;

  /// The app's session, when there is one.
  final PersonnelSession? Function() _session;

  static PersonnelSession? _noSession() => null;

  bool _isSigningIn = false;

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

  /// TEMPORARY: signs in through the demo service, which checks nothing,
  /// then opens the dashboard. A double tap signs in once.
  ///
  /// Replace the service with real authentication before release. Until
  /// then, anyone can open the personnel pages.
  Future<void> logIn() async {
    if (_isSigningIn) return;
    _isSigningIn = true;
    try {
      final String? personnelId = await _auth.signIn();
      if (personnelId == null) return;
      _session()?.start(personnelId);
      await _pages.open(AppRoutes.personnelDashboard);
    } finally {
      _isSigningIn = false;
    }
  }
}
