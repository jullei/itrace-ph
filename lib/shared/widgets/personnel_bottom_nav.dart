import 'dart:math';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// The tabs of the personnel side.
enum PersonnelTab {
  home('Home', 'nav_home'),
  reports('Reports', 'nav_reports'),
  records('Records', 'nav_records'),
  related('Related', 'nav_related'),
  access('Access', 'nav_access');

  const PersonnelTab(this.label, this.icon);

  final String label;
  final String icon;
}

/// Bottom navigation for authorized personnel.
class PersonnelBottomNav extends StatelessWidget {
  const PersonnelBottomNav({
    super.key,
    required this.selectedTab,
    required this.onSelect,
    this.isSelectedTappable = false,
  });

  final PersonnelTab selectedTab;

  /// Called when a tab that is not selected is tapped.
  final ValueChanged<PersonnelTab> onSelect;

  /// For a page that belongs to a tab but is not its own page, such as
  /// Notifications under Home: the highlighted tab then returns to it.
  final bool isSelectedTappable;

  @override
  Widget build(BuildContext context) {
    // Figma leaves 16 below the items. Use more if the phone needs it.
    final double bottomSpace = max(16, MediaQuery.paddingOf(context).bottom);

    return Material(
      color: AppColors.pureWhite,
      child: Container(
        height: 60 + bottomSpace,
        padding: EdgeInsets.only(top: 8, bottom: bottomSpace),
        // Drawn on top, so the line does not push the items down.
        foregroundDecoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.softGrey)),
        ),
        // Keeps the labels inside the bar when the phone uses large text.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Row(
            children: [
              for (final tab in PersonnelTab.values)
                Expanded(
                  child: _NavItem(
                    tab: tab,
                    isSelected: tab == selectedTab,
                    onTap: tab == selectedTab && !isSelectedTappable
                        ? null
                        : () => onSelect(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.tab, required this.isSelected, this.onTap});

  final PersonnelTab tab;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = isSelected ? AppColors.burgundy : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Container(
            width: 68,
            height: 52,
            padding: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.paleBlush : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                PersonnelTabIcon(tab: tab, color: color, selected: isSelected),
                const SizedBox(height: 5),
                Text(
                  tab.label,
                  maxLines: 1,
                  style: AppTextStyles.navLabel.copyWith(
                    // Deep Burgundy is readable on Pale Blush; Burgundy is not.
                    color: isSelected ? AppColors.deepBurgundy : color,
                    fontWeight: isSelected ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tab's icon, the same in the bottom bar and the side rail.
///
/// Home is the same house as on the Admin and Reporting User pages: an
/// outline, filled in when selected. The other tabs use the officer icon
/// files. All are 22 px and take the color given.
class PersonnelTabIcon extends StatelessWidget {
  const PersonnelTabIcon({
    super.key,
    required this.tab,
    required this.color,
    this.selected = false,
  });

  static const double size = 22;

  final PersonnelTab tab;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    if (tab == PersonnelTab.home) {
      return Icon(
        selected ? Icons.home_rounded : Icons.home_outlined,
        size: size,
        color: color,
      );
    }
    return Image.asset(
      'assets/icons/${tab.icon}.png',
      width: size,
      height: size,
      color: color,
      excludeFromSemantics: true,
    );
  }
}
