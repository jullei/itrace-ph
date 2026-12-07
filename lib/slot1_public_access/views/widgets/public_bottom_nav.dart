import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_type.dart';

/// The tabs that can be the current page.
enum PublicNavTab { home, explore, guide }

/// Bottom navigation for guests: Home, Explore, Guide and Log in.
///
/// The selected tab needs no callback, because its page is already open.
/// Log in is never selected: it opens the Log In page.
class PublicBottomNav extends StatelessWidget {
  const PublicBottomNav({
    super.key,
    required this.selectedTab,
    this.onHome,
    this.onExplore,
    this.onGuide,
    required this.onLogIn,
  });

  final PublicNavTab selectedTab;
  final VoidCallback? onHome;
  final VoidCallback? onExplore;
  final VoidCallback? onGuide;
  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    final List<VoidCallback?> actions = [onHome, onExplore, onGuide, onLogIn];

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
            onDestinationSelected: (index) => actions[index]?.call(),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.search_rounded),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Guide',
              ),
              NavigationDestination(
                icon: Icon(Icons.login_rounded),
                label: 'Log in',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PublicNavigationRail extends StatelessWidget {
  const PublicNavigationRail({
    super.key,
    required this.selectedTab,
    this.onHome,
    this.onExplore,
    this.onGuide,
    required this.onLogIn,
  });

  final PublicNavTab selectedTab;
  final VoidCallback? onHome;
  final VoidCallback? onExplore;
  final VoidCallback? onGuide;
  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    final List<VoidCallback?> actions = [onHome, onExplore, onGuide, onLogIn];

    return NavigationRailTheme(
      data: NavigationRailThemeData(
        backgroundColor: AppColors.pureWhite,
        indicatorColor: AppColors.paleBlush,
        selectedIconTheme: const IconThemeData(
          color: AppColors.burgundy,
          size: 22,
        ),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.textMuted,
          size: 22,
        ),
        selectedLabelTextStyle: AppType.nav.copyWith(
          color: AppColors.burgundy,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: AppType.nav.copyWith(
          color: AppColors.textMuted,
        ),
      ),
      child: NavigationRail(
        selectedIndex: selectedTab.index,
        labelType: NavigationRailLabelType.all,
        onDestinationSelected: (index) => actions[index]?.call(),
        destinations: const [
          NavigationRailDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: Text('Home'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.search_rounded),
            label: Text('Explore'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: Text('Guide'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.login_rounded),
            label: Text('Log in'),
          ),
        ],
      ),
    );
  }
}
