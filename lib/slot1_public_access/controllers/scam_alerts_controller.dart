import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../models/sample_scam_alerts.dart';
import '../models/scam_alert.dart';
import '../models/scam_alert_filter.dart';

/// Keeps the selected filter and handles the screen's navigation.
class ScamAlertsController extends ChangeNotifier {
  ScamAlertsController(this._navigator) : _pages = PageOpener(_navigator);

  final NavigatorState _navigator;
  final PageOpener _pages;

  ScamAlertFilter _selectedFilter = ScamAlertFilter.all;

  ScamAlertFilter get selectedFilter => _selectedFilter;

  /// The alerts that match the selected filter.
  ///
  /// Static sample data until the backend exists.
  List<ScamAlert> get visibleAlerts =>
      sampleScamAlerts.where(_selectedFilter.matches).toList();

  void selectFilter(ScamAlertFilter filter) {
    if (filter == _selectedFilter) return;

    _selectedFilter = filter;
    notifyListeners();
  }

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
