import 'dart:async';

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
    ScamAlertSource? source,
  }) : _tab = initialTab,
       _source = source ?? scamAlertSource,
       _navigation = PublicNavigation(navigator) {
    unawaited(loadAlerts());
  }

  final ScamAlertSource _source;
  final PublicNavigation _navigation;

  ExploreTab _tab;
  ScamAlertFilter _filter = ScamAlertFilter.all;
  List<ScamAlert> _alerts = [];
  String? _alertError;
  bool _isLoadingAlerts = false;
  bool _isDisposed = false;

  ExploreTab get tab => _tab;
  ScamAlertFilter get filter => _filter;
  String? get alertError => _alertError;
  bool get isLoadingAlerts => _isLoadingAlerts;

  /// The published alerts that match the selected filter.
  List<ScamAlert> get visibleAlerts => _alerts.where(_filter.matches).toList();

  bool get hasAlerts => _alerts.isNotEmpty;

  Future<void> loadAlerts() async {
    if (_isLoadingAlerts || _isDisposed) return;
    _isLoadingAlerts = true;
    _alertError = null;
    notifyListeners();
    try {
      _alerts = await _source.loadAlerts();
    } on ScamAlertLoadFailure catch (error) {
      _alertError = error.message;
    } finally {
      if (!_isDisposed) {
        _isLoadingAlerts = false;
        notifyListeners();
      }
    }
  }

  void retryAlerts() => unawaited(loadAlerts());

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

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
