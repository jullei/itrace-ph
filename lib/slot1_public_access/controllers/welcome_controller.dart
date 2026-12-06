import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';

/// Handles the three choices on the Welcome screen (Figma 1.1.2).
class WelcomeController {
  WelcomeController(NavigatorState navigator)
    : _pages = PageOpener(navigator);

  final PageOpener _pages;

  Future<void> logIn() => _pages.open(AppRoutes.login);

  Future<void> createAccount() => _pages.open(AppRoutes.register);

  Future<void> continueAsGuest() => _pages.open(AppRoutes.publicDashboard);
}
