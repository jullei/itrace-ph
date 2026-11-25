import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../controllers/public_dashboard_controller.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/explore_tile.dart';
import 'widgets/login_reminder.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/report_banner.dart';
import 'widgets/scam_alert_card.dart';

/// Figma 1.2 Public Dashboard.
class PublicDashboardView extends StatefulWidget {
  const PublicDashboardView({super.key});

  @override
  State<PublicDashboardView> createState() => _PublicDashboardViewState();
}

class _PublicDashboardViewState extends State<PublicDashboardView> {
  static const SizedBox _gap = SizedBox(height: 12.66);
  static const SizedBox _tileGap = SizedBox(width: 8.44);

  late final PublicDashboardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PublicDashboardController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PublicBottomNav(
        selectedTab: PublicNavTab.home,
        onExplore: _controller.openScamAlerts,
        onGuide: _controller.openGuide,
        onLogIn: _controller.logIn,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.screenPadding,
            8.44,
            AppConstants.screenPadding,
            16.88,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardHeader(onLogIn: _controller.logIn),
              _gap,
              ReportBanner(onReport: _controller.reportNow),
              _gap,
              const _SectionHeading(title: 'Explore'),
              _gap,
              _buildExploreTiles(),
              _gap,
              _SectionHeading(
                title: 'Latest scam alerts',
                onSeeAll: _controller.openScamAlerts,
              ),
              for (final alert in _controller.latestAlerts) ...[
                _gap,
                ScamAlertCard(alert: alert),
              ],
              _gap,
              const LoginReminder(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExploreTiles() {
    // IntrinsicHeight keeps the tiles equally tall if a label wraps.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ExploreTile(
              label: 'Scam Alerts',
              iconPath: 'assets/icons/alert.png',
              iconSize: 20.045,
              onTap: _controller.openScamAlerts,
            ),
          ),
          _tileGap,
          Expanded(
            child: ExploreTile(
              label: 'Safety Tips',
              // Figma exports this icon together with its background.
              iconPath: 'assets/icons/check_tile.png',
              iconSize: 35.87,
              onTap: _controller.openSafetyTips,
            ),
          ),
          _tileGap,
          Expanded(
            child: ExploreTile(
              label: 'About',
              iconPath: 'assets/icons/info.png',
              iconSize: 20.045,
              onTap: _controller.openAbout,
            ),
          ),
        ],
      ),
    );
  }
}

/// Section title with an optional "See all" link.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4.22),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.sectionTitle.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
          if (onSeeAll != null)
            Semantics(
              button: true,
              child: InkWell(
                onTap: onSeeAll,
                child: Text(
                  'See all',
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: AppColors.burgundy,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
