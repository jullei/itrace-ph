import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../shared/widgets/status_pill.dart';
import '../../slot1_public_access/models/account.dart';
import '../../slot1_public_access/views/widgets/auth_page.dart';
import '../controllers/reporting_dashboard_controller.dart';
import '../models/incident_category_icon.dart';
import '../models/reporting_dashboard.dart';
import '../services/reporting_dashboard_source.dart';
import 'widgets/dashboard_parts.dart';
import 'widgets/slot4_colors.dart';
import 'widgets/slot4_page.dart';

/// Figma 4.1–4.4 Reporting User Dashboard (Final Paper 2.3.4.1 and 5.3).
///
/// The first screen after a Reporting User logs in. Everything comes from
/// the user's own reports and is read again each time the dashboard shows.
class ReportingUserDashboardView extends StatefulWidget {
  const ReportingUserDashboardView({super.key, this.profile, this.source});

  /// The account from the log in, when the app has it.
  final AccountProfile? profile;

  /// Replaces the app's data source, for tests.
  final ReportingDashboardSource? source;

  @override
  State<ReportingUserDashboardView> createState() =>
      _ReportingUserDashboardViewState();
}

class _ReportingUserDashboardViewState
    extends State<ReportingUserDashboardView> {
  late final ReportingDashboardController _controller;
  Animation<double>? _coverage;

  static const Duration _step = Duration(milliseconds: 60);

  @override
  void initState() {
    super.initState();
    _controller = ReportingDashboardController(
      Navigator.of(context),
      profile: widget.profile,
      source: widget.source,
    );
    _controller.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // When a tab or page above the dashboard closes, the dashboard shows
    // again: read the counts again (Final Paper 2.3.4.1).
    final Animation<double>? coverage = ModalRoute.of(
      context,
    )?.secondaryAnimation;
    if (coverage != _coverage) {
      _coverage?.removeStatusListener(_onCoverage);
      _coverage = coverage?..addStatusListener(_onCoverage);
    }
  }

  void _onCoverage(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) _controller.load();
  }

  @override
  void dispose() {
    _coverage?.removeStatusListener(_onCoverage);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final ReportingDashboard? data = _controller.data;
        final DashboardLoad state = _controller.state;
        final Widget greeting = DashboardGreeting(
          initials: _controller.initials,
          firstName: _controller.firstName,
          badge: _controller.unreadBadge,
          onBell: _controller.openNotifications,
        );
        final List<Widget> hero = [
          Entrance(child: ReportNowCard(onReport: _controller.reportNow)),
          if (_controller.actionNeededText != null)
            RowCard(
              icon: Icons.error_outline_rounded,
              title: 'Action needed',
              subtitle: _controller.actionNeededText!,
              onTap: _controller.openActionNeeded,
              color: Slot4Colors.infoTint,
              borderColor: null,
              iconBackground: AppColors.pureWhite,
              iconColor: Slot4Colors.info,
              textColor: Slot4Colors.info,
              subtitleColor: Slot4Colors.info,
              chevronColor: Slot4Colors.info,
            ),
        ];
        final Widget glance = Entrance(
          delay: _step,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Slot4SectionTitle('My reports at a glance'),
              const SizedBox(height: AppSpacing.sm),
              GlanceCounts(
                total: data?.total ?? 0,
                needsMoreInformation: data?.needsMoreInformation ?? 0,
                resolved: data?.resolved ?? 0,
                hidden: data == null,
              ),
              if (_controller.draftText != null) ...[
                const SizedBox(height: 14),
                RowCard(
                  icon: Icons.edit_outlined,
                  title: 'Continue your draft',
                  subtitle: _controller.draftText!,
                  onTap: _controller.openDraft,
                  iconBackground: Slot4Colors.draftTint,
                  iconColor: Slot4Colors.draft,
                  borderColor: Slot4Colors.draftBorder,
                  dashed: true,
                ),
              ],
            ],
          ),
        );
        final bool isLoaded = switch (state) {
          DashboardLoad.failed => false,
          DashboardLoad.loading when data == null => false,
          _ => true,
        };
        final List<Widget> status = switch (state) {
          DashboardLoad.failed => <Widget>[
            DashboardLoadError(onRetry: _controller.retry),
          ],
          DashboardLoad.loading when data == null => <Widget>[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.burgundy,
                  semanticsLabel: 'Loading your reports',
                ),
              ),
            ),
          ],
          _ => const <Widget>[],
        };
        return Slot4Page(
          gap: 22,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xs,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          bottomNavigationBar: ReportingBottomNav(
            selectedTab: ReportingTab.home,
            onSelected: _controller.selectTab,
          ),
          railTab: ReportingTab.home,
          onRailTab: _controller.selectTab,
          // Wide windows: the greeting across the top, then Report Now
          // beside the counts, then the shortcuts beside Recent activity.
          wideBody: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xl,
            children: [
              greeting,
              Slot4Columns(
                left: hero,
                right: [glance],
                leftFlex: 1,
                rightFlex: 1,
              ),
              ...status,
              if (isLoaded)
                Slot4Columns(
                  left: [
                    Entrance(delay: _step * 2, child: _shortcuts()),
                  ],
                  right: [
                    Entrance(delay: _step * 3, child: _recentActivity(data)),
                  ],
                  leftFlex: 1,
                  rightFlex: 1,
                ),
            ],
          ),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                greeting,
                const SizedBox(height: AppSpacing.sm),
                hero.first,
                if (hero.length > 1) ...[
                  const SizedBox(height: 14),
                  hero.last,
                ],
              ],
            ),
            glance,
            ...status,
            if (isLoaded) ...[
              Entrance(delay: _step * 2, child: _shortcuts()),
              Entrance(delay: _step * 3, child: _recentActivity(data)),
            ],
          ],
        );
      },
    );
  }

  Widget _shortcuts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Slot4SectionTitle('What would you like to do?'),
        const SizedBox(height: AppSpacing.sm),
        RowCard(
          icon: Icons.note_add_outlined,
          title: 'Submit Incident Report',
          subtitle: 'Opens the report form',
          onTap: _controller.reportNow,
        ),
        const SizedBox(height: AppSpacing.sm - 2),
        _tileRow(
          ShortcutTile(
            icon: Icons.format_list_bulleted_rounded,
            label: 'View & Track\nReports',
            onTap: _controller.openMyReports,
          ),
          ShortcutTile(
            icon: Icons.menu_book_outlined,
            label: 'Reporting\nGuide',
            onTap: _controller.openGuide,
          ),
        ),
        const SizedBox(height: AppSpacing.sm - 2),
        _tileRow(
          ShortcutTile(
            icon: Icons.manage_accounts_outlined,
            label: 'Profile &\nSettings',
            onTap: _controller.openProfile,
          ),
          ShortcutTile(
            icon: Icons.explore_outlined,
            label: 'Explore',
            onTap: _controller.openExplore,
          ),
        ),
      ],
    );
  }

  /// Two tiles side by side, equally tall even if a label wraps.
  Widget _tileRow(Widget left, Widget right) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm - 2,
        children: [
          Expanded(child: left),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget _recentActivity(ReportingDashboard? data) {
    final RecentReport? recent = data?.recent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Slot4SectionTitle(
          'Recent activity',
          action: recent == null ? null : 'See all',
          onAction: _controller.openMyReports,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (recent == null)
          NoReportsCard(onStart: _controller.reportNow)
        else
          Slot4Card(
            onTap: _controller.openRecent,
            padding: const EdgeInsets.all(14),
            semanticsLabel:
                '${recent.title}. ${_controller.recentMeta}. '
                '${recent.status.label}',
            child: Row(
              children: [
                CircleIcon(
                  incidentCategoryIcon(recent.category),
                  background: AppColors.cream,
                  color: AppColors.warningText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recent.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _controller.recentMeta ?? '',
                        style: AppType.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      StatusPill(status: recent.status),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: Slot4Colors.subtle,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
