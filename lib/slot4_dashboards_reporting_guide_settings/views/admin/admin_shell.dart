import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../slot1_public_access/views/widgets/itrace_logo.dart';
import '../../controllers/admin_controllers.dart';
import '../widgets/slot4_colors.dart';

/// Window widths where the Admin layout changes (Flutter's adaptive design
/// guidance: compact, medium, expanded). Based on the window, not on the
/// kind of device, so a narrow browser window gets the phone layout.
abstract final class AdminBreakpoints {
  /// From here a side rail replaces the bottom bar.
  static const double medium = 600;

  /// From here the rail shows labels, and lists become tables.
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

const List<IconData> _tabIcons = [
  Icons.home_outlined,
  Icons.fact_check_outlined,
  Icons.people_outline_rounded,
  Icons.manage_accounts_outlined,
  Icons.shield_outlined,
];

const List<IconData> _tabSelectedIcons = [
  Icons.home_rounded,
  Icons.fact_check_rounded,
  Icons.people_rounded,
  Icons.manage_accounts_rounded,
  Icons.shield_rounded,
];

/// The frame of every Admin screen.
///
/// Phones: the content, with the bottom bar Home, Screening, Users,
/// Officers and Account (Figma 4.23). Wider windows (tablets, browsers):
/// the same tabs in a side rail, with the content centered at a readable
/// width. [onBack] adds the Back button (Final Paper 5.2.1).
class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.tab,
    required this.children,
    this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.bottomBar,
    this.maxWidth = 1120,
    this.gap = AppSpacing.md,
    this.hideNavOnPhone = false,
    this.onReturn,
  });

  final AdminTab tab;
  final List<Widget> children;
  final String? title;
  final String? subtitle;
  final VoidCallback? onBack;

  /// A button at the end of the title row, such as Add officer.
  final Widget? trailing;

  /// Buttons kept at the bottom on phones; centered after the content on
  /// wider windows.
  final Widget? bottomBar;
  final double maxWidth;
  final double gap;

  /// A detail screen: on phones, no bottom bar, and [bottomBar] stays at
  /// the bottom (Figma 4.28, 4.33, 4.36, 4.40).
  final bool hideNavOnPhone;

  /// Called when a tab opened from this screen closes again.
  final VoidCallback? onReturn;

  /// Detail screens: no bottom bar on phones, their buttons at the bottom.
  bool get _isDetail => hideNavOnPhone;

  @override
  Widget build(BuildContext context) {
    final bool isWide = AdminBreakpoints.isWide(context);
    final AdminTabs tabs = AdminTabs(Navigator.of(context));
    void select(AdminTab selected) {
      if (selected == tab && !_isDetail) return;
      tabs.open(selected).then((_) => onReturn?.call());
    }

    final Widget content = _Content(
      maxWidth: maxWidth,
      gap: gap,
      isWide: isWide,
      header: title == null
          ? null
          : _Header(
              title: title!,
              subtitle: subtitle,
              onBack: onBack,
              trailing: trailing,
              isLarge: !_isDetail,
            ),
      footer: isWide ? bottomBar : null,
      children: children,
    );

    if (!isWide) {
      return Scaffold(
        backgroundColor: AppColors.mistWhite,
        body: SafeArea(bottom: _isDetail && bottomBar == null, child: content),
        bottomNavigationBar: _isDetail
            ? (bottomBar == null ? null : _DockedButtons(child: bottomBar!))
            : AdminBottomNav(selectedTab: tab, onSelected: select),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.mistWhite,
      body: SafeArea(
        // Stretch: the page fills the height and starts at the top, rather
        // than sitting in the middle of the window.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminRail(selectedTab: tab, onSelected: select),
            const VerticalDivider(width: 1, color: Slot4Colors.line),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.maxWidth,
    required this.gap,
    required this.isWide,
    required this.children,
    this.header,
    this.footer,
  });

  final double maxWidth;
  final double gap;
  final bool isWide;
  final Widget? header;
  final Widget? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final double side = isWide ? AppSpacing.xxl : AppSpacing.page;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        side,
        isWide ? AppSpacing.xl : AppSpacing.md,
        side,
        AppSpacing.xl,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [
              ?header,
              ...children,
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Align(
                    alignment: Alignment.center,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: footer,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.isLarge,
    this.subtitle,
    this.onBack,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: IconButton(
              onPressed: onBack,
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              color: AppColors.textDark,
            ),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: onBack != null ? 6 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: (isLarge ? AppType.headline : AppType.titleSmall)
                        .copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppType.small.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _DockedButtons extends StatelessWidget {
  const _DockedButtons({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.mistWhite,
        border: Border(top: BorderSide(color: Slot4Colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The Admin's bottom bar on phones (Figma 4.23).
class AdminBottomNav extends StatelessWidget {
  const AdminBottomNav({
    super.key,
    required this.selectedTab,
    required this.onSelected,
  });

  final AdminTab selectedTab;
  final ValueChanged<AdminTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.softGrey)),
      ),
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
            onDestinationSelected: (i) => onSelected(AdminTab.values[i]),
            destinations: [
              for (final AdminTab tab in AdminTab.values)
                NavigationDestination(
                  icon: Icon(_tabIcons[tab.index]),
                  selectedIcon: Icon(_tabSelectedIcons[tab.index]),
                  label: tab.label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The same tabs as a side rail on wider windows; with labels beside the
/// icons from [AdminBreakpoints.expanded].
class AdminRail extends StatelessWidget {
  const AdminRail({
    super.key,
    required this.selectedTab,
    required this.onSelected,
  });

  final AdminTab selectedTab;
  final ValueChanged<AdminTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final bool isExtended = AdminBreakpoints.isExpanded(context);
    return NavigationRail(
      extended: isExtended,
      minExtendedWidth: 220,
      backgroundColor: AppColors.pureWhite,
      indicatorColor: AppColors.paleBlush,
      labelType: isExtended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      selectedIndex: selectedTab.index,
      onDestinationSelected: (i) => onSelected(AdminTab.values[i]),
      selectedIconTheme: const IconThemeData(color: AppColors.burgundy),
      unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
      selectedLabelTextStyle: AppType.label.copyWith(
        color: AppColors.burgundy,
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
              isExtended ? 'iTracePH Admin' : 'Admin',
              style: AppType.captionStrong.copyWith(
                color: AppColors.deepBurgundy,
              ),
            ),
          ],
        ),
      ),
      destinations: [
        for (final AdminTab tab in AdminTab.values)
          NavigationRailDestination(
            icon: Icon(_tabIcons[tab.index]),
            selectedIcon: Icon(_tabSelectedIcons[tab.index]),
            label: Text(tab.label),
          ),
      ],
    );
  }
}

/// Opens [builder] from the bottom on phones and as a centered dialog on
/// wider windows, where a sheet from the bottom of a browser looks lost.
Future<T?> showAdminSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (AdminBreakpoints.isWide(context)) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.pureWhite,
        insetPadding: const EdgeInsets.all(AppSpacing.xl),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: builder(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context),
    ),
  );
}
