import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../models/guide_step.dart';
import 'public_navigation.dart';

/// Keeps the selected tab of the Guide page (Figma 1.7).
class GuideController extends ChangeNotifier {
  GuideController(
    NavigatorState navigator, {
    GuideTab initialTab = GuideTab.getStarted,
  }) : _tab = initialTab,
       _navigation = PublicNavigation(navigator);

  final PublicNavigation _navigation;
  GuideTab _tab;

  GuideTab get tab => _tab;

  List<GuideStep> get steps => switch (_tab) {
    GuideTab.getStarted => getStartedSteps,
    GuideTab.fileReport => fileReportSteps,
  };

  void selectTab(GuideTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  Future<void> createAccount() => _navigation.open(AppRoutes.register);

  Future<void> logIn() => _navigation.logIn();

  /// Visitors log in first; the report form comes after (Figma 1.7.2).
  Future<void> startReport() => _navigation.logIn();

  void goHome() => _navigation.home();

  void openExplore() => _navigation.switchToExplore();
}
