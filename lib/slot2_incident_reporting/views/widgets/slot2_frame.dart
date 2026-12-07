import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/models/reporter_tab.dart';
import '../../../shared/widgets/reporting_bottom_nav.dart';
import '../../../slot4_dashboards_reporting_guide_settings/views/widgets/slot4_page.dart';
import 'flow_widgets.dart';

/// The frame around the Slot 2 screens (the report form and "Report
/// submitted"). It follows the Slot 4 window rules ([Slot4Breakpoints]):
///  * phones (under 600 px wide, or a phone turned sideways): the bottom bar
///    and a content column up to [AppSpacing.maxContentWidth],
///  * tablets and desktop windows: the same four tabs in a side rail
///    ([ReportingRail]) and a wider content column up to [wideMaxWidth].
///
/// The rail and the content always sit in the same place in the widget tree,
/// so resizing the window keeps the scroll position and what was typed.
class Slot2Frame extends StatelessWidget {
  const Slot2Frame({
    super.key,
    required this.onTab,
    required this.body,
    this.wideMaxWidth = 760,
  });

  /// Called when a tab is chosen (see ReporterTabs).
  final ValueChanged<ReporterTab> onTab;
  final Widget body;
  final double wideMaxWidth;

  /// True on tablets and desktop windows.
  static bool isWide(BuildContext context) => Slot4Breakpoints.isWide(context);

  @override
  Widget build(BuildContext context) {
    final bool wide = isWide(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: wide ? null : ReportBottomNav(onSelect: onTab),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              // Home is highlighted like on the dashboard, and stays
              // tappable so it still asks about saving a draft.
              ReportingRail(
                selectedTab: ReportingTab.home,
                isSelectedTappable: true,
                onSelected: (ReportingTab t) => onTab(ReporterTab.values[t.index]),
              )
            else
              const SizedBox.shrink(),
            if (wide)
              const VerticalDivider(width: 1, color: AppColors.softGrey)
            else
              const SizedBox.shrink(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: wide ? wideMaxWidth : AppSpacing.maxContentWidth,
                  ),
                  child: body,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
