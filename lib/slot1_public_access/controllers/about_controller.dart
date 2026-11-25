import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../models/about_content.dart';

/// Provides the About content and handles the screen's navigation.
class AboutController {
  AboutController(this._navigator) : _pages = PageOpener(_navigator);

  final NavigatorState _navigator;
  final PageOpener _pages;

  List<AboutFeature> get features => aboutFeatures;

  List<AboutRole> get roles => aboutRoles;

  void goBack() => _navigator.maybePop();

  /// Returns to the dashboard already open below this screen.
  void goHome() {
    _navigator.popUntil(
      (route) =>
          route.settings.name == AppRoutes.publicDashboard || route.isFirst,
    );
  }

  Future<void> openGuide() => _pages.open(AppRoutes.reportingGuide);

  Future<void> logIn() => _pages.open(AppRoutes.accountType);
}
