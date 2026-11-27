import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';

/// Handles Figma 6.11 Access Denied.
///
/// It is reached only by its route: a server would send people here when
/// it refuses access. Nothing is recorded.
class AccessDeniedController extends ChangeNotifier {
  AccessDeniedController(NavigatorState navigator, this._isOnlyPage)
    : _navigator = navigator,
      _tabs = PersonnelTabs(navigator);

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;

  /// Whether this is the only page, as when the route is opened directly.
  final bool Function() _isOnlyPage;

  bool _isLeaving = false;

  void goBack() => _navigator.maybePop();

  /// Leaves exactly one dashboard. A second tap does nothing.
  ///
  /// Usually that is the Home tab's behavior. If this is the only page,
  /// there is no dashboard below, so this page is replaced by one.
  void goHome() {
    if (_isLeaving) return;
    _isLeaving = true;
    if (_isOnlyPage()) {
      _navigator.pushReplacementNamed(AppRoutes.personnelDashboard);
    } else {
      _tabs.open(PersonnelTab.home);
    }
  }
}
