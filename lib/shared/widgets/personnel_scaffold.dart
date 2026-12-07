import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'app_rail.dart';
import 'personnel_bottom_nav.dart';

/// Window widths where the personnel layout changes. These are the same
/// numbers as the Admin and Reporting User layouts, so all three roles
/// switch at the same size. They follow the window, not the kind of device:
/// a narrow browser window gets the phone layout.
abstract final class PersonnelBreakpoints {
  /// From here a side rail replaces the bottom bar.
  static const double medium = AppBreakpoints.medium;

  /// From here the rail shows its labels beside the icons.
  static const double expanded = AppBreakpoints.expanded;

  /// Below this height the window is a phone turned sideways, which keeps
  /// the phone layout and its bottom bar.
  static const double minWideHeight = AppBreakpoints.minWideHeight;

  static bool isWide(BuildContext context) => AppBreakpoints.isWide(context);

  static bool isExpanded(BuildContext context) =>
      AppBreakpoints.isExpanded(context);
}

/// The frame of every Authorized Officer screen that belongs to a tab.
///
/// Phones: the [body] with the bottom bar Home, Reports, Records, Related
/// and Access. Wider windows (tablets, browsers): the same five tabs in a
/// side rail, and the [body] beside it.
class PersonnelScaffold extends StatelessWidget {
  const PersonnelScaffold({
    super.key,
    required this.selectedTab,
    required this.onSelect,
    required this.body,
    this.isSelectedTappable = false,
  });

  final PersonnelTab selectedTab;

  /// Called when a tab that is not selected is chosen.
  final ValueChanged<PersonnelTab> onSelect;

  /// For a page that belongs to a tab but is not its own page, such as
  /// Notifications under Home: the highlighted tab then returns to it.
  final bool isSelectedTappable;

  final Widget body;

  @override
  Widget build(BuildContext context) {
    if (!PersonnelBreakpoints.isWide(context)) {
      return Scaffold(
        bottomNavigationBar: PersonnelBottomNav(
          selectedTab: selectedTab,
          isSelectedTappable: isSelectedTappable,
          onSelect: onSelect,
        ),
        body: body,
      );
    }
    return Scaffold(
      body: AppRailLayout(
        rail: PersonnelRail(
          selectedTab: selectedTab,
          isSelectedTappable: isSelectedTappable,
          onSelect: onSelect,
        ),
        body: body,
      ),
    );
  }
}

/// The personnel tabs as a side rail on wider windows.
class PersonnelRail extends StatelessWidget {
  const PersonnelRail({
    super.key,
    required this.selectedTab,
    required this.onSelect,
    this.isSelectedTappable = false,
  });

  final PersonnelTab selectedTab;
  final ValueChanged<PersonnelTab> onSelect;
  final bool isSelectedTappable;

  @override
  Widget build(BuildContext context) {
    return AppRail(
      role: 'Officer',
      selectedIndex: selectedTab.index,
      onSelected: (i) {
        final PersonnelTab tab = PersonnelTab.values[i];
        if (tab == selectedTab && !isSelectedTappable) return;
        onSelect(tab);
      },
      items: [
        for (final PersonnelTab tab in PersonnelTab.values)
          AppRailItem(
            icon: _TabIcon(tab: tab, color: AppColors.textMuted),
            selectedIcon: _TabIcon(tab: tab, color: AppColors.burgundy),
            label: tab.label,
          ),
      ],
    );
  }
}

/// The same icon files as the bottom bar.
class _TabIcon extends StatelessWidget {
  const _TabIcon({required this.tab, required this.color});

  final PersonnelTab tab;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/icons/${tab.icon}.png',
      width: 22,
      height: 22,
      color: color,
      excludeFromSemantics: true,
    );
  }
}
