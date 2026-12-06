import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../utils/form_rules.dart';

/// Shows the time left in a log-in lockout (Figma 1.2.5), from the time the
/// server says the lock ends.
///
/// The time counts down once a second while the page is open.
class LoginLockedController extends ChangeNotifier {
  LoginLockedController(
    this._navigator, {
    required DateTime? until,
    DateTime Function()? clock,
  }) : _pages = PageOpener(_navigator) {
    final DateTime now = (clock ?? DateTime.now)();
    _secondsLeft = until == null ? 0 : until.difference(now).inSeconds;
    if (_secondsLeft < 0) _secondsLeft = 0;
    if (_secondsLeft > 0) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  final NavigatorState _navigator;
  final PageOpener _pages;
  Timer? _ticker;
  int _secondsLeft = 0;

  /// "14:32".
  String get timeLeft =>
      FormRules.minutesSeconds(Duration(seconds: _secondsLeft));

  void _tick() {
    if (_secondsLeft > 0) _secondsLeft--;
    if (_secondsLeft == 0) _ticker?.cancel();
    notifyListeners();
  }

  Future<void> resetPassword() => _pages.open(AppRoutes.forgotPassword);

  void backToWelcome() {
    _navigator.popUntil(
      (route) => route.settings.name == AppRoutes.welcome || route.isFirst,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
