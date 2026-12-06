import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../slot1_public_access/services/account_service.dart';
import '../services/signed_in_reporting_user.dart';

/// Ends a Reporting User's session: Log Out (Figma 4.22) and an expired
/// session (Figma 4.18). Either way the protected screens close, so they
/// cannot be reopened with Back.
class ReportingSessionEnd {
  ReportingSessionEnd(this._navigator, {this._accounts});

  final NavigatorState _navigator;
  final AccountService? _accounts;
  bool _isEnding = false;

  /// True while the session is being ended.
  bool get isEnding => _isEnding;

  /// Log Out: ends the session and opens the Welcome Screen. Reports and
  /// saved drafts stay in the account (Final Paper 2.3.4.3).
  Future<void> logOut() async {
    if (!await _end()) return;
    _navigator.pushNamedAndRemoveUntil(AppRoutes.welcome, (_) => false);
  }

  /// The session expired: the screens close and Session expired shows, with
  /// Welcome below it. Changes that were not saved are not kept.
  Future<void> sessionExpired() async {
    if (!await _end()) return;
    _navigator
      ..pushNamedAndRemoveUntil(AppRoutes.welcome, (_) => false)
      ..pushNamed(AppRoutes.sessionExpired);
  }

  /// Signs out. False when another call is already doing it.
  Future<bool> _end() async {
    if (_isEnding) return false;
    _isEnding = true;
    SignedInReportingUser.current = null;
    try {
      await (_accounts ?? accountService).logOut();
    } catch (_) {
      // The session ends on this phone even if the server is not reached.
    }
    return true;
  }
}
