import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/services/backend_session.dart';
import '../../shared/utils/base_controller.dart';
import '../../slot1_public_access/services/account_service.dart';
import '../services/tracking_exception.dart';

/// Parent of the Slot 3 controllers.
///
/// Adds to [BaseController]:
///  * [failure]: why the last call failed, when a screen has to react to it
///    (session expired, access blocked, ...);
///  * the way out of an expired session ([logInAgain]) and of a suspended
///    account (opened automatically);
///  * a clock, so "3 days left" can be tested;
///  * a safe notify for work that finishes after the screen closed.
abstract class TrackingController extends BaseController {
  TrackingController(this.navigator, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  @protected
  final NavigatorState navigator;

  final DateTime Function() _clock;

  TrackingFailure? _failure;
  bool _isDisposed = false;
  bool _isLeaving = false;

  /// The current time. Use this instead of DateTime.now().
  DateTime get now => _clock();

  bool get isDisposed => _isDisposed;

  TrackingFailure? get failure => _failure;

  /// The session ended: show "Session expired" with Log in again.
  bool get isSessionExpired => _failure == TrackingFailure.sessionExpired;

  /// The report is not the user's: show Access Blocked.
  bool get isAccessBlocked => _failure == TrackingFailure.accessBlocked;

  /// Like [runAction], and remembers why it failed in [failure].
  @protected
  Future<bool> runTracked(Future<void> Function() action) {
    return runAction(() async {
      _failure = null;
      try {
        await action();
      } catch (error) {
        noteFailure(error);
        rethrow;
      }
    });
  }

  /// Remembers [error] in [failure]. A suspended account leaves for the
  /// Account suspended page at once.
  @protected
  void noteFailure(Object error) {
    _failure = error is TrackingException ? error.failure : null;
    if (_failure == TrackingFailure.accountSuspended) _leaveForSuspended();
  }

  @protected
  void clearFailure() => _failure = null;

  /// For work that can finish after the screen was closed.
  @protected
  void notifyIfAlive() {
    if (!_isDisposed) notifyListeners();
  }

  /// "Log in again" on the Session expired panel. Ends the session and opens
  /// the Log In page with "Your session has expired. Please log in again."
  Future<void> logInAgain() async {
    if (_isLeaving) return;
    _isLeaving = true;
    try {
      await accountService.logOut();
    } catch (_) {
      // The session is already over; nothing more to end.
    }
    BackendSession.end();
    if (navigator.mounted) {
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (_) => false,
        arguments: true,
      );
    }
  }

  void _leaveForSuspended() {
    if (_isLeaving) return;
    _isLeaving = true;
    BackendSession.end();
    if (navigator.mounted) {
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.accountSuspended,
        (_) => false,
      );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
