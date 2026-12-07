import 'package:flutter/material.dart';

import '../../slot1_public_access/views/widgets/itrace_logo.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_type.dart';
import 'personnel_bottom_nav.dart';

/// Window widths where the personnel layout changes. These are the same
/// numbers as the Admin and Reporting User layouts, so all three roles
/// switch at the same size. They follow the window, not the kind of device:
/// a narrow browser window gets the phone layout.
abstract final class PersonnelBreakpoints {
  /// From here a side rail replaces the bottom bar.
  static const double medium = 600;

  /// From here the rail shows its labels beside the icons.
  static const double expanded = 1024;

  /// Below this height the window is a phone turned sideways, which keeps
  /// the phone layout and its bottom bar.
  static const double minWideHeight = 480;

  static bool isWide(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    return size.width >= medium && size.height >= minWideHeight;
  }

  static bool isExpanded(BuildContext context) =>
      isWide(context) && MediaQuery.sizeOf(context).width >= expanded;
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
      body: Row(
        // Stretch, so the page fills the height and its content starts at
        // the top. A Row centers its children by default.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(
            child: PersonnelRail(
              selectedTab: selectedTab,
              isSelectedTappable: isSelectedTappable,
              onSelect: onSelect,
            ),
          ),
          const VerticalDivider(width: 1, color: AppColors.softGrey),
          Expanded(child: body),
        ],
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
    final bool isExtended = PersonnelBreakpoints.isExpanded(context);
    return NavigationRail(
      extended: isExtended,
      minExtendedWidth: 220,
      backgroundColor: AppColors.pureWhite,
      indicatorColor: AppColors.paleBlush,
      labelType: isExtended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      selectedIndex: selectedTab.index,
      onDestinationSelected: (i) {
        final PersonnelTab tab = PersonnelTab.values[i];
        if (tab == selectedTab && !isSelectedTappable) return;
        onSelect(tab);
      },
      selectedLabelTextStyle: AppType.label.copyWith(
        color: AppColors.deepBurgundy,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: AppType.label.copyWith(
        color: AppColors.textMuted,
      ),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          children: [
            const ITraceLogo(size: 40),
            const SizedBox(height: 6),
            Text(
              isExtended ? 'iTracePH Officer' : 'Officer',
              style: AppType.captionStrong.copyWith(
                color: AppColors.deepBurgundy,
              ),
            ),
          ],
        ),
      ),
      destinations: [
        for (final PersonnelTab tab in PersonnelTab.values)
          NavigationRailDestination(
            icon: _TabIcon(tab: tab, color: AppColors.textMuted),
            selectedIcon: _TabIcon(tab: tab, color: AppColors.burgundy),
            label: Text(tab.label),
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
