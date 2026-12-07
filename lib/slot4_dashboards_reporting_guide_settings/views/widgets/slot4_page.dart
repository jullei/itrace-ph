import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../shared/widgets/reporting_bottom_nav.dart';
import '../../../slot1_public_access/views/widgets/auth_page.dart';
import '../../../slot1_public_access/views/widgets/itrace_logo.dart';
import 'slot4_colors.dart';

/// Window widths where the Slot 4 screens change layout (Flutter's adaptive
/// design guidance). Based on the window, not the device: a narrow browser
/// window gets the phone layout.
abstract final class Slot4Breakpoints {
  /// From here a side rail replaces the bottom bar and content widens.
  static const double medium = 600;

  /// Below this height the window is a phone turned sideways, which keeps
  /// the phone layout and its bottom bar.
  static const double minWideHeight = 480;

  /// Content at least this wide shows sections side by side.
  static const double twoColumns = 700;

  static bool isWide(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    return size.width >= medium && size.height >= minWideHeight;
  }
}

/// The frame of the Reporting User's Slot 4 screens.
///
/// Phones: exactly the approved mobile layout ([AuthPage] with the bottom
/// bar). Tablets and browsers: the same tabs in a side rail, a page title,
/// and content up to [wideMaxWidth], arranged by [wideBody] (columns side by
/// side) or, without it, the phone sections at the wider width. Buttons in
/// [footer] and [bottomBar] sit at the end, at button width, placed by
/// [wideButtonsAlignment] (centered by default).
class Slot4Page extends StatelessWidget {
  const Slot4Page({
    super.key,
    required this.children,
    this.title,
    this.onBack,
    this.footer = const [],
    this.bottomBar,
    this.bottomNavigationBar,
    this.gap = AppSpacing.xl,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xs,
      AppSpacing.page,
      AppSpacing.xl,
    ),
    this.railTab,
    this.onRailTab,
    this.wideBody,
    this.wideTitle,
    this.wideMaxWidth = 1080,
    this.wideCard = false,
    this.wideButtonsAlignment = Alignment.center,
  });

  // The phone layout, passed to AuthPage as it is.
  final List<Widget> children;
  final String? title;
  final VoidCallback? onBack;
  final List<Widget> footer;
  final Widget? bottomBar;
  final Widget? bottomNavigationBar;
  final double gap;
  final EdgeInsets padding;

  /// The tab highlighted in the side rail; null highlights none.
  final ReportingTab? railTab;

  /// Opens a tab from the side rail. Null hides the rail.
  final ValueChanged<ReportingTab>? onRailTab;

  /// The desktop arrangement of the content. Defaults to [children].
  final Widget? wideBody;

  /// The page title on wide windows, when the phone screen has none in its
  /// top bar (for example the dashboard). Defaults to [title].
  final String? wideTitle;
  final double wideMaxWidth;

  /// Puts the content in a white card, for forms on wide windows.
  final bool wideCard;

  /// Where the buttons sit under the content on wide windows.
  final AlignmentGeometry wideButtonsAlignment;

  @override
  Widget build(BuildContext context) {
    if (!Slot4Breakpoints.isWide(context)) {
      return AuthPage(
        title: title,
        onBack: onBack,
        footer: footer,
        bottomBar: bottomBar,
        bottomNavigationBar: bottomNavigationBar,
        gap: gap,
        padding: padding,
        children: children,
      );
    }

    final String? heading = wideTitle ?? title;
    Widget body =
        wideBody ??
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: children,
        );
    if (wideCard) {
      body = Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: Slot4Colors.line),
        ),
        child: body,
      );
    }
    final List<Widget> buttons = [...footer, ?bottomBar];

    final Widget content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxxl,
        AppSpacing.xl,
        AppSpacing.xxxl,
        AppSpacing.xxxl,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wideMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              if (heading != null || onBack != null)
                _WideHeader(title: heading, onBack: onBack),
              body,
              if (buttons.isNotEmpty)
                Align(
                  alignment: wideButtonsAlignment,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: buttons,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.mistWhite,
      body: SafeArea(
        // Stretch: the page fills the height and starts at the top, rather
        // than sitting in the middle of the window.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onRailTab != null) ...[
              ReportingRail(selectedTab: railTab, onSelected: onRailTab!),
              const VerticalDivider(width: 1, color: Slot4Colors.line),
            ],
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}

class _WideHeader extends StatelessWidget {
  const _WideHeader({this.title, this.onBack});

  final String? title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null) ...[
          IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppColors.textDark,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        if (title != null)
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title!,
                style: AppType.headline.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

const List<IconData> _icons = [
  Icons.home_outlined,
  Icons.format_list_bulleted_rounded,
  Icons.menu_book_outlined,
  Icons.person_outline_rounded,
];

const List<IconData> _selectedIcons = [
  Icons.home_rounded,
  Icons.format_list_bulleted_rounded,
  Icons.menu_book_rounded,
  Icons.person_rounded,
];

const List<String> _labels = ['Home', 'My Reports', 'Guide', 'Profile'];

/// The Reporting User's tabs (Home, My Reports, Guide, Profile) as a side
/// rail on wide windows, styled like the bottom bar; labels beside the
/// icons on large windows.
class ReportingRail extends StatelessWidget {
  const ReportingRail({
    super.key,
    required this.selectedTab,
    required this.onSelected,
    this.isSelectedTappable = false,
  });

  final ReportingTab? selectedTab;
  final ValueChanged<ReportingTab> onSelected;

  /// Tapping the highlighted tab still calls [onSelected] (the report form
  /// uses this so Home can ask about saving a draft).
  final bool isSelectedTappable;

  @override
  Widget build(BuildContext context) {
    final bool isExtended = MediaQuery.sizeOf(context).width >= 1024;
    return NavigationRail(
      extended: isExtended,
      minExtendedWidth: 220,
      backgroundColor: AppColors.pureWhite,
      indicatorColor: AppColors.paleBlush,
      labelType: isExtended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      selectedIndex: selectedTab?.index,
      onDestinationSelected: (i) {
        final ReportingTab tab = ReportingTab.values[i];
        if (isSelectedTappable || tab != selectedTab) onSelected(tab);
      },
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
              'iTracePH',
              style: AppType.captionStrong.copyWith(
                color: AppColors.deepBurgundy,
              ),
            ),
          ],
        ),
      ),
      destinations: [
        for (final ReportingTab tab in ReportingTab.values)
          NavigationRailDestination(
            icon: Icon(_icons[tab.index]),
            selectedIcon: Icon(_selectedIcons[tab.index]),
            label: Text(_labels[tab.index]),
          ),
      ],
    );
  }
}

/// Two columns side by side when the content is wide enough
/// ([Slot4Breakpoints.twoColumns]); otherwise [left] then [right], stacked.
class Slot4Columns extends StatelessWidget {
  const Slot4Columns({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 3,
    this.rightFlex = 2,
    this.gap = AppSpacing.xl,
  });

  final List<Widget> left;
  final List<Widget> right;
  final int leftFlex;
  final int rightFlex;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < Slot4Breakpoints.twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [...left, ...right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            Expanded(
              flex: leftFlex,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: left,
              ),
            ),
            Expanded(
              flex: rightFlex,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: right,
              ),
            ),
          ],
        );
      },
    );
  }
}
