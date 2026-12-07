import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_type.dart';

/// The Reporting User's tabs (Final Paper 5.2): Home, My Reports, Guide and
/// Profile.
enum ReportingTab { home, myReports, guide, profile }

/// Bottom navigation of the Reporting User screens (Figma 4.1).
///
/// Used by the dashboard (Slot 4), My Reports (Slot 3), the Reporting Guide
/// and Profile and Settings (Slot 4). Selecting the tab that is already
/// open does nothing.
class ReportingBottomNav extends StatelessWidget {
  const ReportingBottomNav({
    super.key,
    required this.selectedTab,
    required this.onSelected,
    this.isSelectedTappable = false,
  });

  final ReportingTab selectedTab;
  final ValueChanged<ReportingTab> onSelected;

  /// For a page that sits above a tab without being that tab's own page,
  /// such as the Report an Incident form above Home: tapping the highlighted
  /// tab then still calls [onSelected].
  final bool isSelectedTappable;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.softGrey)),
      ),
      // Keeps the labels inside the bar when the phone uses large text.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.pureWhite,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            height: 68,
            indicatorColor: AppColors.paleBlush,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                size: 22,
                color: states.contains(WidgetState.selected)
                    ? AppColors.burgundy
                    : AppColors.textMuted,
              ),
            ),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppType.nav.copyWith(
                      color: AppColors.burgundy,
                      fontWeight: FontWeight.w600,
                    )
                  : AppType.nav.copyWith(color: AppColors.textMuted),
            ),
          ),
          child: NavigationBar(
            selectedIndex: selectedTab.index,
            onDestinationSelected: (index) {
              final ReportingTab tab = ReportingTab.values[index];
              if (tab != selectedTab || isSelectedTappable) onSelected(tab);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.format_list_bulleted_rounded),
                label: 'My Reports',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Guide',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
