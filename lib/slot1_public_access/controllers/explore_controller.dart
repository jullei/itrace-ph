import 'package:flutter/widgets.dart';

import '../models/about_content.dart';
import '../models/explore_tab.dart';
import '../models/safety_tip.dart';
import '../models/safety_tips.dart';
import '../models/scam_alert.dart';
import '../models/scam_alert_filter.dart';
import '../services/scam_alert_source.dart';
import 'public_navigation.dart';

/// Keeps the selected tab and filter of the Explore page (Figma 1.6).
class ExploreController extends ChangeNotifier {
  ExploreController(
    NavigatorState navigator, {
    ExploreTab initialTab = ExploreTab.scamAlerts,
    this._source = scamAlertSource,
  }) : _tab = initialTab,
       _navigation = PublicNavigation(navigator);

  final ScamAlertSource _source;
  final PublicNavigation _navigation;

  ExploreTab _tab;
  ScamAlertFilter _filter = ScamAlertFilter.all;

  ExploreTab get tab => _tab;
  ScamAlertFilter get filter => _filter;

  /// The alerts that match the selected filter. Static sample data until the
  /// backend exists.
  List<ScamAlert> get visibleAlerts =>
      _source.alerts.where(_filter.matches).toList();

  List<SafetyTip> get tips => safetyTips;

  List<AboutFeature> get features => aboutFeatures;

  void selectTab(ExploreTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  void selectFilter(ScamAlertFilter filter) {
    if (filter == _filter) return;
    _filter = filter;
    notifyListeners();
  }

  void goHome() => _navigation.home();

  void openGuide() => _navigation.switchToGuide();

  Future<void> logIn() => _navigation.logIn();
}
