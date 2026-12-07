import 'package:flutter/material.dart';

import '../../../app/app_routes.dart';
import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../controllers/admin_controllers.dart';
import '../../models/admin_models.dart';
import '../../services/admin_source.dart';
import '../widgets/dashboard_parts.dart';
import '../widgets/profile_parts.dart';
import 'admin_parts.dart';
import 'admin_shell.dart';

/// Figma 4.23 Admin Dashboard, 4.24 nothing pending and 4.25 loading
/// failed (Final Paper 2.3.4.4.1). No notification bell: the Pending
/// screenings count and Waiting for final review show what needs the
/// Admin.
class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key, this.source});

  /// Replaces the app's data source, for tests.
  final AdminSource? source;

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late final AdminLoader<AdminDashboard> _loader = AdminLoader(
    (widget.source ?? adminSource).dashboard,
    onSessionExpired: _sessionEnd.sessionExpired,
  );

  @override
  void initState() {
    super.initState();
    _loader.load();
    adminChanges.addListener(_reload);
  }

  void _reload() {
    if (mounted) _loader.load();
  }

  @override
  void dispose() {
    adminChanges.removeListener(_reload);
    _loader.dispose();
    super.dispose();
  }

  Future<void> _openTab(AdminTab tab) async {
    await AdminTabs(Navigator.of(context)).open(tab);
    if (mounted) await _loader.load();
  }

  Future<void> _review(ScreeningItem item) async {
    await Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminScreeningDetails, arguments: item.screeningId);
    if (mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final AdminDashboard? data = _loader.data;
        return AdminShell(
          tab: AdminTab.home,
          onReturn: _loader.load,
          gap: AppSpacing.lg,
          children: [
            _Greeting(account: data?.account),
            _Counts(
              counts: data?.counts,
              onScreening: () => _openTab(AdminTab.screening),
              onOfficers: () => _openTab(AdminTab.officers),
              onUsers: () => _openTab(AdminTab.users),
            ),
            if (_loader.state == AdminLoad.loading) const AdminLoading(),
            if (_loader.state == AdminLoad.failed)
              AdminLoadError(
                title: 'Unable to load the dashboard.',
                onRetry: _loader.load,
              ),
            if (_loader.state == AdminLoad.loaded && data != null) ...[
              const Slot4SectionTitle('Admin functions'),
              _Functions(onOpen: _openTab),
              Slot4SectionTitle(
                'Waiting for final review',
                action: data.oldest == null ? null : 'See all',
                onAction: () => _openTab(AdminTab.screening),
              ),
              if (data.oldest == null)
                const AdminEmpty(
                  icon: Icons.fact_check_outlined,
                  title: 'No reports waiting for final review.',
                  message:
                      'Reports appear here after an officer completes all '
                      'five checks.',
                )
              else
                ScreeningCard(
                  item: data.oldest!,
                  showChecks: false,
                  onReview: () => _review(data.oldest!),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.account});

  final AdminAccount? account;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InitialsAvatar(initials: account?.initials ?? '', size: 52),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning,',
                style: AppType.small.copyWith(color: AppColors.textMuted),
              ),
              Semantics(
                header: true,
                child: Text(
                  account?.title ?? 'Admin',
                  style: AppType.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const AdminChip('Admin'),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pending screenings, Authorized Officers, Active users and Suspended
/// users: two by two on phones, in one row on wider windows. Hidden, not
/// shown as 0, until they load (Final Paper 5.5.1).
class _Counts extends StatelessWidget {
  const _Counts({
    required this.counts,
    required this.onScreening,
    required this.onOfficers,
    required this.onUsers,
  });

  final AdminCounts? counts;
  final VoidCallback onScreening;
  final VoidCallback onOfficers;
  final VoidCallback onUsers;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tiles = [
      AdminCountTile(
        value: counts?.pendingScreenings,
        label: 'Pending screenings',
        background: AdminColors.pendingTint,
        color: AdminColors.pending,
        onTap: counts == null ? null : onScreening,
      ),
      AdminCountTile(
        value: counts?.authorizedOfficers,
        label: 'Authorized Officers',
        background: AdminColors.officerTint,
        color: AdminColors.officer,
        onTap: counts == null ? null : onOfficers,
      ),
      AdminCountTile(
        value: counts?.activeUsers,
        label: 'Active users',
        background: AppColors.successTint,
        color: AppColors.successGreen,
        onTap: counts == null ? null : onUsers,
      ),
      AdminCountTile(
        value: counts?.suspendedUsers,
        label: 'Suspended users',
        background: AppColors.paleBlush,
        color: AppColors.deepBurgundy,
        onTap: counts == null ? null : onUsers,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final int perRow = constraints.maxWidth >= 720 ? 4 : 2;
        return Column(
          spacing: AppSpacing.sm,
          children: [
            for (int start = 0; start < tiles.length; start += perRow)
              Row(
                spacing: AppSpacing.sm,
                children: [
                  for (final Widget tile in tiles.skip(start).take(perRow))
                    Expanded(child: tile),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Second Screening, User Management and Officer Accounts: stacked on
/// phones, side by side on wide windows.
class _Functions extends StatelessWidget {
  const _Functions({required this.onOpen});

  final ValueChanged<AdminTab> onOpen;

  @override
  Widget build(BuildContext context) {
    final List<Widget> cards = [
      RowCard(
        icon: Icons.fact_check_outlined,
        title: 'Second Screening',
        subtitle: 'Final review of officer-verified reports',
        onTap: () => onOpen(AdminTab.screening),
      ),
      RowCard(
        icon: Icons.people_outline_rounded,
        title: 'User Management',
        subtitle: 'Active and Suspended accounts',
        onTap: () => onOpen(AdminTab.users),
      ),
      RowCard(
        icon: Icons.manage_accounts_outlined,
        title: 'Officer Accounts',
        subtitle: 'Add officers and assign cities (NCR)',
        onTap: () => onOpen(AdminTab.officers),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(spacing: AppSpacing.sm, children: cards);
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [for (final Widget card in cards) Expanded(child: card)],
          ),
        );
      },
    );
  }
}
