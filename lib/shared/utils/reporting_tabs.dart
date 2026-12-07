import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../widgets/reporting_bottom_nav.dart';

/// Switches between the Reporting User's tabs.
///
/// The dashboard always stays underneath: Home returns to it, and the other
/// tabs replace whatever is above it, so tabs never pile up and Back from a
/// tab returns to the dashboard (Final Paper 2.3.3.6). A quick second tap
/// ends in the same place, so no tap needs to be ignored.
class ReportingTabs {
  ReportingTabs(this._navigator);

  final NavigatorState _navigator;

  void open(ReportingTab tab) {
    final String? route = switch (tab) {
      ReportingTab.home => null,
      ReportingTab.myReports => AppRoutes.myReports,
      ReportingTab.guide => AppRoutes.reportingGuide,
      ReportingTab.profile => AppRoutes.profileSettings,
    };

    if (route == null) {
      _navigator.popUntil(_isDashboard);
    } else {
      _navigator.pushNamedAndRemoveUntil(route, _isDashboard);
    }
  }

  static bool _isDashboard(Route<dynamic> page) =>
      page.settings.name == AppRoutes.reportingUserDashboard || page.isFirst;
}
