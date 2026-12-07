import 'package:flutter/material.dart';

import '../../shared/constants/app_spacing.dart';
import '../controllers/public_dashboard_controller.dart';
import 'widgets/auth_page.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/explore_tile.dart';
import 'widgets/info_row.dart';
import 'widgets/notice_banner.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/report_banner.dart';
import 'widgets/scam_alert_card.dart';

/// Figma 1.1.3 Guest Home (Public Dashboard).
class PublicDashboardView extends StatefulWidget {
  const PublicDashboardView({super.key});

  @override
  State<PublicDashboardView> createState() => _PublicDashboardViewState();
}

class _PublicDashboardViewState extends State<PublicDashboardView> {
  late final PublicDashboardController _controller;

  static const Duration _step = Duration(milliseconds: 60);

  @override
  void initState() {
    super.initState();
    _controller = PublicDashboardController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      gap: AppSpacing.md,
      bottomNavigationBar: PublicBottomNav(
        selectedTab: PublicNavTab.home,
        onExplore: _controller.openScamAlerts,
        onGuide: _controller.openGuide,
        onLogIn: _controller.logIn,
      ),
      sideNavigation: PublicRail(
        selectedTab: PublicNavTab.home,
        onExplore: _controller.openScamAlerts,
        onGuide: _controller.openGuide,
        onLogIn: _controller.logIn,
      ),
      children: [
        DashboardHeader(onLogIn: _controller.logIn),
        Entrance(child: ReportBanner(onReport: _controller.reportNow)),
        Entrance(
          delay: _step,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              const SectionTitle(title: 'Explore'),
              _exploreTiles(),
              InfoRow(
                title: 'Track a report',
                description:
                    'Log in to follow each report from Submitted to '
                    'Resolved.',
                icon: Icons.schedule_rounded,
                onTap: _controller.trackReport,
              ),
            ],
          ),
        ),
        Entrance(
          delay: _step * 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              SectionTitle(
                title: 'Latest scam alerts',
                onSeeAll: _controller.openScamAlerts,
              ),
              for (final alert in _controller.latestAlerts)
                ScamAlertCard(alert: alert),
              const NoticeBanner(
                message: 'Log in to report an incident and track its status.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _exploreTiles() {
    // Equal heights even if a label wraps with large text.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Expanded(
            child: ExploreTile(
              label: 'Scam Alerts',
              icon: Icons.warning_amber_rounded,
              onTap: _controller.openScamAlerts,
            ),
          ),
          Expanded(
            child: ExploreTile(
              label: 'Safety Tips',
              icon: Icons.check_rounded,
              onTap: _controller.openSafetyTips,
            ),
          ),
          Expanded(
            child: ExploreTile(
              label: 'About',
              icon: Icons.info_outline_rounded,
              onTap: _controller.openAbout,
            ),
          ),
        ],
      ),
    );
  }
}
