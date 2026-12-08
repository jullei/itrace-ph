import 'package:flutter/widgets.dart';

import '../models/about_content.dart';
import '../models/explore_tab.dart';
import '../models/safety_tip.dart';
import '../models/safety_tips.dart';
import 'public_navigation.dart';

/// Keeps the selected tab of the Explore page (Figma 1.6).
class ExploreController extends ChangeNotifier {
  ExploreController(
    NavigatorState navigator, {
    ExploreTab initialTab = ExploreTab.safetyTips,
  }) : _tab = initialTab,
       _navigation = PublicNavigation(navigator);

  final PublicNavigation _navigation;

  ExploreTab _tab;

  ExploreTab get tab => _tab;

  List<SafetyTip> get tips => safetyTips;

  List<AboutFeature> get features => aboutFeatures;

  void selectTab(ExploreTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  void goHome() => _navigation.home();

  void openGuide() => _navigation.switchToGuide();

  Future<void> logIn() => _navigation.logIn();
}
