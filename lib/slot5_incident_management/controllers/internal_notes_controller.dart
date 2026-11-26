import 'package:flutter/widgets.dart';

import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';

/// Handles the Internal Notes screen's navigation.
///
/// READ-ONLY DEMONSTRATION. Notes cannot be written, saved, edited or deleted,
/// and nothing is logged.
///
/// NOT PROTECTED: the screen's "Authorized Personnel Only" label is not true
/// yet, and its demo note says so. Real authentication must guard this page
/// before release.
class InternalNotesController {
  InternalNotesController(this._navigator) : _tabs = PersonnelTabs(_navigator);

  final NavigatorState _navigator;
  final PersonnelTabs _tabs;

  void goBack() => _navigator.maybePop();

  /// Same as the Home tab: leaves exactly one dashboard. A second tap finds
  /// the dashboard already on top and does nothing.
  void goHome() => _tabs.open(PersonnelTab.home);

  void openTab(PersonnelTab tab) => _tabs.open(tab);
}
