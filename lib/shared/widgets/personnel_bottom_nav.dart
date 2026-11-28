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
                Image.asset(
                  'assets/icons/${tab.icon}.png',
                  width: 22,
                  height: 22,
                  color: color,
                  excludeFromSemantics: true,
                ),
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
