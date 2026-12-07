import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/explore_controller.dart';
import '../models/scam_alert.dart';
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
import 'widgets/scam_alert_feed_state.dart';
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => AuthPage(
        gap: AppSpacing.md,
        maxContentWidth: AppSpacing.maxWideContentWidth,
        onBack: widget.signedIn ? () => Navigator.of(context).maybePop() : null,
        bottomNavigationBar: widget.signedIn
            ? null
            : PublicBottomNav(
                selectedTab: PublicNavTab.explore,
                onHome: _controller.goHome,
                onGuide: _controller.openGuide,
                onLogIn: _controller.logIn,
              ),
        wideNavigationRail: widget.signedIn
            ? null
            : PublicNavigationRail(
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
            onSelected: _controller.selectTab,
          ),
          TabPageSwitcher(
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
            children: _alertResults(),
          ),
        ),
      ],
    );
  }

  List<Widget> _alertResults() {
    if (_controller.isLoadingAlerts || _controller.alertError != null) {
      return [
        ScamAlertFeedState(
          isLoading: _controller.isLoadingAlerts,
          error: _controller.alertError,
          isEmpty: false,
          emptyMessage: '',
          onRetry: _controller.retryAlerts,
        ),
      ];
    }

    if (!_controller.hasAlerts) {
      return [
        const ScamAlertFeedState(
          isLoading: false,
          error: null,
          isEmpty: true,
          emptyMessage: 'There are no published scam alerts yet.',
        ),
      ];
    }

    final List<ScamAlert> alerts = _controller.visibleAlerts;
    if (alerts.isEmpty) {
      return [
        const ScamAlertFeedState(
          isLoading: false,
          error: null,
          isEmpty: true,
          emptyMessage: 'No alerts match this filter.',
        ),
      ];
    }

    return [
      _responsiveCards([
        for (final alert in alerts) ScamAlertCard(alert: alert),
      ]),
    ];
  }

  Widget _responsiveCards(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < Slot1Breakpoints.twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: children,
          );
        }
        final double cardWidth = (constraints.maxWidth - AppSpacing.sm) / 2;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final child in children)
              SizedBox(width: cardWidth, child: child),
          ],
        );
      },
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
        _responsiveCards([
          for (final tip in _controller.tips) SafetyTipRow(tip: tip),
        ]),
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
        _responsiveCards([
          for (final feature in _controller.features)
            InfoRow(
              title: feature.title,
              description: feature.description,
              icon: feature.icon,
            ),
        ]),
      ],
    );
  }
}
