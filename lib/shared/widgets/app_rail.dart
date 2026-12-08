import 'package:flutter/material.dart';

import '../../slot1_public_access/views/widgets/itrace_logo.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_type.dart';

/// Window sizes where every role's layout changes: guests, Reporting Users,
/// Authorized Officers and the Admin switch at the same size. They follow
/// the window, not the kind of device: a narrow browser window gets the
/// phone layout.
abstract final class AppBreakpoints {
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

/// One tab of an [AppRail].
class AppRailItem {
  const AppRailItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Widget icon;
  final Widget selectedIcon;
  final String label;
}

/// The side navigation of every role on wider windows, in the Slot 4 design:
/// the iTracePH logo and name at the top, then the tabs. Labels sit beside
/// the icons from [AppBreakpoints.expanded] and under them below it. The
/// bottom bars on phones use the same colors.
class AppRail extends StatelessWidget {
  const AppRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.role,
  });

  final List<AppRailItem> items;

  /// The highlighted tab; null when none is (Log in for guests).
  final int? selectedIndex;
  final ValueChanged<int> onSelected;

  /// Shown with the app name, such as "Admin" or "Officer".
  final String? role;

  @override
  Widget build(BuildContext context) {
    final bool isExtended =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.expanded;
    final String brand = isExtended
        ? (role == null ? 'iTracePH' : 'iTracePH $role')
        : (role ?? 'iTracePH');
    return NavigationRail(
      extended: isExtended,
      minExtendedWidth: 220,
      backgroundColor: AppColors.pureWhite,
      indicatorColor: AppColors.paleBlush,
      labelType: isExtended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      // 22 px, as on the bottom bars, so every role's icons are one size.
      selectedIconTheme: const IconThemeData(color: AppColors.burgundy, size: 22),
      unselectedIconTheme: const IconThemeData(color: AppColors.textMuted, size: 22),
      // Deep Burgundy keeps the label readable on the Pale Blush highlight
      // (6.2:1), as on the bottom bars.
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
              brand,
              style: AppType.captionStrong.copyWith(
                color: AppColors.deepBurgundy,
              ),
            ),
          ],
        ),
      ),
      destinations: [
        for (final AppRailItem item in items)
          NavigationRailDestination(
            icon: item.icon,
            selectedIcon: item.selectedIcon,
            label: Text(item.label),
          ),
      ],
    );
  }
}

/// A rail beside [body] on wider windows, with the same divider for every
/// role.
class AppRailLayout extends StatelessWidget {
  const AppRailLayout({super.key, required this.rail, required this.body});

  final Widget rail;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Row(
      // Stretch, so the page fills the height and its content starts at the
      // top. A Row centers its children by default.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SafeArea(right: false, child: rail),
        const VerticalDivider(width: 1, color: AppColors.softGrey),
        Expanded(child: body),
      ],
    );
  }
}
