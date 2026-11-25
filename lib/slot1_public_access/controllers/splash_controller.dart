import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/constants/app_constants.dart';

/// Moves from Splash to Welcome, once, after a short delay.
class SplashController {
  SplashController(this._navigator);

  final NavigatorState _navigator;
  Timer? _timer;

  /// Starts the countdown. Calling it again does nothing.
  void start() {
    _timer ??= Timer(AppConstants.splashDuration, _openWelcome);
  }

  void _openWelcome() {
    // Replacing Splash means the back button cannot return to it.
    _navigator.pushReplacementNamed(AppRoutes.welcome);
  }

  /// Cancels the countdown if the screen closes early.
  void dispose() => _timer?.cancel();
}
