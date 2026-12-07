import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../models/scam_alert.dart';
import '../services/scam_alert_source.dart';
import 'public_navigation.dart';

/// Provides the Guest Home content and handles its actions (Figma 1.1.3).
class PublicDashboardController extends ChangeNotifier {
  PublicDashboardController(NavigatorState navigator, {ScamAlertSource? source})
    : _source = source ?? scamAlertSource,
      _navigation = PublicNavigation(navigator) {
    unawaited(loadAlerts());
  }

  final ScamAlertSource _source;
  final PublicNavigation _navigation;

  static const int _latestAlertCount = 2;
  List<ScamAlert> _alerts = [];
  String? _alertError;
  bool _isLoadingAlerts = false;
  bool _isDisposed = false;

  String? get alertError => _alertError;
  bool get isLoadingAlerts => _isLoadingAlerts;
  bool get hasAlerts => _alerts.isNotEmpty;

  /// The two most recently updated published alerts.
  List<ScamAlert> get latestAlerts {
    final List<ScamAlert> alerts = [..._alerts]
      ..sort((a, b) => a.recency.compareTo(b.recency));
    return alerts.take(_latestAlertCount).toList();
  }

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

  Future<void> logIn() => _navigation.logIn();

  /// Guests must log in before they can report or track an incident.
  Future<void> reportNow() => _navigation.logIn();

  Future<void> trackReport() => _navigation.logIn();

  Future<void> openScamAlerts() => _navigation.open(AppRoutes.scamAlerts);

  Future<void> openSafetyTips() => _navigation.open(AppRoutes.safetyTips);

  Future<void> openAbout() => _navigation.open(AppRoutes.about);

  Future<void> openGuide() => _navigation.open(AppRoutes.publicGuide);

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
