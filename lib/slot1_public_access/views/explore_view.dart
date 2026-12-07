import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/explore_controller.dart';
import '../models/explore_tab.dart';
import '../models/scam_alert_filter.dart';
import 'widgets/about_intro_card.dart';
import 'widgets/alert_filter_chip.dart';
import 'widgets/auth_page.dart';
import 'widgets/info_row.dart';
import 'widgets/notice_banner.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/safety_tip_row.dart';
import 'widgets/scam_alert_card.dart';
import 'widgets/segmented_tabs.dart';

/// Figma 1.6 Explore: Scam Alerts and Updates, Safety Tips and About
/// iTracePH, as three tabs of one page. Tab pages slide horizontally; filters
/// fade between their results.
class ExploreView extends StatefulWidget {
  const ExploreView({
    super.key,
    this.initialTab = ExploreTab.scamAlerts,
    this.signedIn = false,
  });

  final ExploreTab initialTab;

  /// Opened from a dashboard while logged in (Final Paper 5.2): the same
  /// content with a Back button instead of the guest tabs.
  final bool signedIn;

  @override
  State<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<ExploreView> {
  late final ExploreController _controller;
  int _slideDirection = 1;

  @override
  void initState() {
    super.initState();
    _controller = ExploreController(
      Navigator.of(context),
      initialTab: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectTab(ExploreTab tab) {
    _slideDirection = tab.index > _controller.tab.index ? 1 : -1;
    _controller.selectTab(tab);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => AuthPage(
        gap: AppSpacing.md,
        onBack: widget.signedIn ? () => Navigator.of(context).maybePop() : null,
        bottomNavigationBar: widget.signedIn
            ? null
            : PublicBottomNav(
                selectedTab: PublicNavTab.explore,
                onHome: _controller.goHome,
                onGuide: _controller.openGuide,
                onLogIn: _controller.logIn,
              ),
        sideNavigation: widget.signedIn
            ? null
            : PublicRail(
                selectedTab: PublicNavTab.explore,
                onHome: _controller.goHome,
                onGuide: _controller.openGuide,
                onLogIn: _controller.logIn,
              ),
        children: [
          const AuthHeading('Explore'),
          SegmentedTabs<ExploreTab>(
            values: ExploreTab.values,
            labelOf: (tab) => tab.label,
            selected: _controller.tab,
            onSelected: _selectTab,
          ),
          TabPageSwitcher(
            direction: _slideDirection,
            child: KeyedSubtree(
              key: ValueKey<ExploreTab>(_controller.tab),
              child: switch (_controller.tab) {
                ExploreTab.scamAlerts => _scamAlerts(),
                ExploreTab.safetyTips => _safetyTips(),
                ExploreTab.about => _about(),
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Figma 1.6.1.
  Widget _scamAlerts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        // Chips wrap onto a second line if large text needs the room.
        Wrap(
          spacing: AppSpacing.xs - 2,
          runSpacing: AppSpacing.xs - 2,
          children: [
            for (final filter in ScamAlertFilter.values)
              AlertFilterChip(
                label: filter.label,
                isSelected: filter == _controller.filter,
                onTap: () => _controller.selectFilter(filter),
              ),
          ],
        ),
        FadeSwitcher(
          child: Column(
            key: ValueKey<ScamAlertFilter>(_controller.filter),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final alert in _controller.visibleAlerts)
                ScamAlertCard(alert: alert),
            ],
          ),
        ),
      ],
    );
  }

  /// Figma 1.6.2.
  Widget _safetyTips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          'Simple habits that keep you and your money safe online.',
          style: AppType.body.copyWith(color: AppColors.textMuted),
        ),
        for (final tip in _controller.tips) SafetyTipRow(tip: tip),
        const NoticeBanner(
          message: 'Think you were scammed? Stop replying and report it.',
        ),
      ],
    );
  }

  /// Figma 1.6.3.
  Widget _about() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const AboutIntroCard(),
        for (final feature in _controller.features)
          InfoRow(
            title: feature.title,
            description: feature.description,
            icon: feature.icon,
          ),
      ],
    );
  }
}
