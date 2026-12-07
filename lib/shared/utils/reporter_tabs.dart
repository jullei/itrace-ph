import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../models/reporter_tab.dart';

/// Switches between the Reporting User tabs, for pages above the dashboard.
///
/// There is always one dashboard underneath, so Back returns to it. Works
/// like PersonnelTabs.
class ReporterTabs {
  ReporterTabs(this._navigator);

  final NavigatorState _navigator;
  bool _isLeaving = false;

  void open(ReporterTab tab) {
    if (_isLeaving) return;

    final String? route = switch (tab) {
      ReporterTab.home => null,
      ReporterTab.myReports => AppRoutes.myReports,
      ReporterTab.guide => AppRoutes.reportingGuide,
      ReporterTab.profile => AppRoutes.profileSettings,
    };

    if (route == null) {
      _navigator.popUntil(_isDashboard);
    } else {
      _isLeaving = true;
      _navigator.pushNamedAndRemoveUntil(route, _isDashboard);
    }
  }

  static bool _isDashboard(Route<dynamic> page) =>
      page.settings.name == AppRoutes.reportingUserDashboard || page.isFirst;
}
