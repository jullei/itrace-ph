import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../widgets/personnel_bottom_nav.dart';

/// Switches between the personnel tabs, for pages above the dashboard.
///
/// There is always one dashboard underneath, so back returns to it.
class PersonnelTabs {
  PersonnelTabs(this._navigator);

  final NavigatorState _navigator;
  bool _isLeaving = false;

  void open(PersonnelTab tab) {
    if (_isLeaving) return;

    final String? route = switch (tab) {
      PersonnelTab.home => null,
      PersonnelTab.reports => AppRoutes.incidentReports,
      PersonnelTab.records => AppRoutes.incidentRecords,
      PersonnelTab.related => AppRoutes.relatedIncidents,
      PersonnelTab.access => AppRoutes.personnelAccess,
    };

    if (route == null) {
      _navigator.popUntil(_isDashboard);
    } else {
      openAboveDashboard(route);
    }
  }

  /// Closes everything above the dashboard, then opens [route].
  void openAboveDashboard(String route, {Object? arguments}) {
    if (_isLeaving) return;

    _isLeaving = true;
    _navigator.pushNamedAndRemoveUntil(
      route,
      _isDashboard,
      arguments: arguments,
    );
  }

  static bool _isDashboard(Route<dynamic> page) =>
      page.settings.name == AppRoutes.personnelDashboard || page.isFirst;
}
