import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';

/// Handles the three actions on the Welcome screen.
class WelcomeController {
  WelcomeController(NavigatorState navigator) : _pages = PageOpener(navigator);

  final PageOpener _pages;

  Future<void> logIn() => _pages.open(AppRoutes.accountType);

  Future<void> createAccount() => _pages.open(AppRoutes.register);

  Future<void> exploreAsGuest() => _pages.open(AppRoutes.publicDashboard);
}
