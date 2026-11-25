import 'dart:math';

import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// The tabs that can be the current page.
enum PublicNavTab { home, explore }

/// Bottom navigation for guests.
///
/// The selected tab needs no callback, because its page is already open.
class PublicBottomNav extends StatelessWidget {
  const PublicBottomNav({
    super.key,
    required this.selectedTab,
    this.onHome,
    this.onExplore,
    required this.onGuide,
    required this.onLogIn,
  });

  final PublicNavTab selectedTab;
  final VoidCallback? onHome;
  final VoidCallback? onExplore;
  final VoidCallback onGuide;
  final VoidCallback onLogIn;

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
              _NavItem(
                label: 'Home',
                icon: 'nav_home',
                isSelected: selectedTab == PublicNavTab.home,
                onTap: onHome,
              ),
              _NavItem(
                label: 'Explore',
                icon: 'nav_explore',
                isSelected: selectedTab == PublicNavTab.explore,
                onTap: onExplore,
              ),
              _NavItem(label: 'Guide', icon: 'nav_guide', onTap: onGuide),
              _NavItem(label: 'Log in', icon: 'nav_login', onTap: onLogIn),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    this.isSelected = false,
    this.onTap,
  });

  final String label;
  final String icon;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = isSelected ? AppColors.burgundy : AppColors.textMuted;

    return Expanded(
      child: Semantics(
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
                    'assets/icons/$icon.png',
                    width: 22,
                    height: 22,
                    color: color,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.navLabel.copyWith(
                      color: color,
                      fontWeight: isSelected ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
