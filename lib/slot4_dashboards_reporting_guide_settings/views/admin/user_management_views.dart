import 'package:flutter/material.dart';

import '../../../app/app_routes.dart';
import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../slot1_public_access/views/widgets/form_parts.dart';
import '../../controllers/admin_controllers.dart';
import '../../models/admin_models.dart';
import '../../services/admin_source.dart';
import '../widgets/dashboard_parts.dart';
import '../widgets/profile_parts.dart';
import '../widgets/slot4_colors.dart';
import 'admin_parts.dart';
import 'admin_shell.dart';
import 'second_screening_views.dart' show AdminGrid;

/// Asks to reactivate [user] (Figma 4.38) and saves it. Returns the
/// updated account, or null when cancelled or not saved.
Future<ManagedUser?> reactivateAccount(
  BuildContext context,
  ManagedUser user, {
  required AdminSource source,
  required AdminSessionEnd sessionEnd,
}) async {
  final bool confirmed = await AdminConfirm.show(
    context,
    icon: Icons.restart_alt_rounded,
    title: 'Reactivate this account?',
    message:
        '${user.name} can log in again and moves back to the Active tab. '
        'Their reports were kept.',
    confirmLabel: 'Reactivate',
  );
  if (!confirmed || !context.mounted) return null;
  try {
    final ManagedUser updated = await source.reactivate(user.userId);
    adminDataChanged();
    if (context.mounted) {
      showAdminMessage(context, '${user.name} can log in again.');
    }
    return updated;
  } catch (error) {
    final String? message = adminErrorMessage(error);
    if (message == null) {
      await sessionEnd.sessionExpired();
    } else if (context.mounted) {
      showAdminMessage(context, message);
    }
    return null;
  }
}

/// Figma 4.34 Active and 4.35 Suspended (Final Paper 2.3.4.4.3): Reporting
/// Users and Authorized Officers, never Admin accounts. Cards on phones,
/// a table on wide windows.
class UserManagementView extends StatefulWidget {
  const UserManagementView({super.key, this.source});

  final AdminSource? source;

  @override
  State<UserManagementView> createState() => _UserManagementViewState();
}

class _UserManagementViewState extends State<UserManagementView> {
  late final AdminSource _source = widget.source ?? adminSource;
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late final AdminLoader<List<ManagedUser>> _loader = AdminLoader(
    _source.users,
    onSessionExpired: _sessionEnd.sessionExpired,
  );
  final TextEditingController _search = TextEditingController();
  UserTab _tab = UserTab.active;

  @override
  void initState() {
    super.initState();
    _loader.load();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _loader.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(ManagedUser user) async {
    await Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminUserDetails, arguments: user);
    if (mounted) await _loader.load();
  }

  Future<void> _reactivate(ManagedUser user) async {
    final ManagedUser? updated = await reactivateAccount(
      context,
      user,
      source: _source,
      sessionEnd: _sessionEnd,
    );
    if (updated != null && mounted) await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final List<ManagedUser> all = _loader.data ?? const [];
        final List<ManagedUser> shown = usersIn(all, _tab, _search.text);
        final int active = usersIn(all, UserTab.active, '').length;
        final int suspended = usersIn(all, UserTab.suspended, '').length;
        return AdminShell(
          tab: AdminTab.users,
          title: 'User Management',
          subtitle: 'Reporting Users and Authorized Officers',
          onBack: Navigator.of(context).canPop()
              ? () => Navigator.of(context).maybePop()
              : null,
          children: [
            _SearchAndTabs(
              search: _search,
              tab: _tab,
              active: _loader.data == null ? null : active,
              suspended: _loader.data == null ? null : suspended,
              onTab: (tab) => setState(() => _tab = tab),
            ),
            ...switch (_loader.state) {
              AdminLoad.loading => const [AdminLoading()],
              AdminLoad.failed => [AdminLoadError(onRetry: _loader.load)],
              AdminLoad.loaded => [
                if (shown.isEmpty)
                  AdminEmpty(
                    icon: Icons.person_search_outlined,
                    title: _search.text.trim().isNotEmpty
                        ? 'No accounts match your search.'
                        : _tab == UserTab.active
                        ? 'No active accounts.'
                        : 'No suspended accounts.',
                  )
                else if (AdminBreakpoints.isExpanded(context))
                  _UserTable(
                    users: shown,
                    tab: _tab,
                    onOpen: _open,
                    onReactivate: _reactivate,
                  )
                else
                  AdminGrid(
                    minWidth: 340,
                    children: [
                      for (final ManagedUser user in shown)
                        _UserCard(
                          user: user,
                          onOpen: () => _open(user),
                          onReactivate: () => _reactivate(user),
                        ),
                    ],
                  ),
                if (_tab == UserTab.suspended) ...[
                  Text(
                    'Appeals and reactivation requests reach the Admin '
                    'through the support email.',
                    textAlign: TextAlign.center,
                    style: AppType.small.copyWith(color: AppColors.textMuted),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: const SupportEmailCard(),
                    ),
                  ),
                ],
              ],
            },
          ],
        );
      },
    );
  }
}

class _SearchAndTabs extends StatelessWidget {
  const _SearchAndTabs({
    required this.search,
    required this.tab,
    required this.active,
    required this.suspended,
    required this.onTab,
  });

  final TextEditingController search;
  final UserTab tab;
  final int? active;
  final int? suspended;
  final ValueChanged<UserTab> onTab;

  @override
  Widget build(BuildContext context) {
    final Widget field = Semantics(
      label: 'Search name or email',
      child: TextField(
        controller: search,
        textInputAction: TextInputAction.search,
        style: AppType.input.copyWith(color: AppColors.textDark),
        decoration: InputDecoration(
          hintText: 'Search name or email',
          hintStyle: AppType.input.copyWith(
            color: AppColors.stoneGrey,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: AppColors.pureWhite,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
            borderSide: const BorderSide(color: AppColors.softGrey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
            borderSide: const BorderSide(
              color: AppColors.burgundy,
              width: AppStroke.thick,
            ),
          ),
        ),
      ),
    );
    final Widget tabs = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Slot4Colors.greyTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          for (final UserTab t in UserTab.values)
            Expanded(
              child: Semantics(
                selected: t == tab,
                button: true,
                child: Material(
                  color: t == tab ? AppColors.pureWhite : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    onTap: () => onTab(t),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        t == UserTab.active
                            ? 'Active${active == null ? '' : ' ($active)'}'
                            : 'Suspended'
                                  '${suspended == null ? '' : ' ($suspended)'}',
                        textAlign: TextAlign.center,
                        style: AppType.label.copyWith(
                          color: t == tab
                              ? AppColors.burgundy
                              : AppColors.textMuted,
                          fontWeight: t == tab
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (!AdminBreakpoints.isWide(context)) {
      return Column(spacing: AppSpacing.sm, children: [field, tabs]);
    }
    return Row(
      spacing: AppSpacing.md,
      children: [
        Expanded(flex: 3, child: field),
        Expanded(flex: 2, child: tabs),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.onOpen,
    required this.onReactivate,
  });

  final ManagedUser user;
  final VoidCallback onOpen;
  final VoidCallback onReactivate;

  @override
  Widget build(BuildContext context) {
    final DateTime? at = user.suspendedAt;
    return Slot4Card(
      onTap: onOpen,
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminPerson(
                  initials: user.initials,
                  name: user.name,
                  detail: user.email,
                  isMuted: user.isSuspended,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (user.isSuspended) ...[
                  Text(
                    [
                      user.suspensionReason ?? 'Suspended',
                      if (at != null) adminDay(at),
                    ].join(' · '),
                    style: AppType.small.copyWith(color: AppColors.textMuted),
                  ),
                  TextButton.icon(
                    onPressed: onReactivate,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reactivate'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.burgundy,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 36),
                      textStyle: AppType.label,
                    ),
                  ),
                ] else
                  Wrap(
                    spacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AdminChip.role(user.role),
                      Text(
                        user.city,
                        style: AppType.small.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (user.isSuspended)
            const AdminChip.suspended()
          else
            const Icon(Icons.chevron_right_rounded, color: Slot4Colors.subtle),
        ],
      ),
    );
  }
}

class _UserTable extends StatelessWidget {
  const _UserTable({
    required this.users,
    required this.tab,
    required this.onOpen,
    required this.onReactivate,
  });

  final List<ManagedUser> users;
  final UserTab tab;
  final ValueChanged<ManagedUser> onOpen;
  final ValueChanged<ManagedUser> onReactivate;

  @override
  Widget build(BuildContext context) {
    final TextStyle cell = AppType.small.copyWith(color: AppColors.textDark);
    if (tab == UserTab.active) {
      return AdminTable(
        columns: const ['Name', 'Email', 'Role', 'City'],
        flex: const [4, 5, 3, 3],
        rows: [
          for (final ManagedUser user in users)
            AdminTableRow(
              onTap: () => onOpen(user),
              cells: [
                AdminPerson(initials: user.initials, name: user.name),
                Text(user.email, style: cell, overflow: TextOverflow.ellipsis),
                AdminChip.role(user.role),
                Text(user.city, style: cell),
              ],
            ),
        ],
      );
    }
    return AdminTable(
      columns: const ['Name', 'Email', 'Reason', 'Suspended', ''],
      flex: const [4, 5, 5, 2, 3],
      rows: [
        for (final ManagedUser user in users)
          AdminTableRow(
            onTap: () => onOpen(user),
            cells: [
              AdminPerson(
                initials: user.initials,
                name: user.name,
                isMuted: true,
              ),
              Text(user.email, style: cell, overflow: TextOverflow.ellipsis),
              Text(user.suspensionReason ?? '', style: cell),
              Text(
                user.suspendedAt == null ? '' : adminDay(user.suspendedAt!),
                style: cell,
              ),
              TextButton.icon(
                onPressed: () => onReactivate(user),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reactivate'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.burgundy,
                  minimumSize: const Size(48, 36),
                  textStyle: AppType.label,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Figma 4.36 User Details and 4.37 Suspend this account?
class UserDetailsView extends StatefulWidget {
  const UserDetailsView({super.key, required this.user, this.source});

  final ManagedUser user;
  final AdminSource? source;

  @override
  State<UserDetailsView> createState() => _UserDetailsViewState();
}

class _UserDetailsViewState extends State<UserDetailsView> {
  late final AdminSource _source = widget.source ?? adminSource;
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late ManagedUser _user = widget.user;
  bool _isSaving = false;

  Future<void> _suspend() async {
    final (String, String)? answer = await showAdminSheet<(String, String)>(
      context,
      builder: (context) => _SuspendSheet(user: _user),
    );
    if (answer == null || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final ManagedUser updated = await _source.suspend(
        _user.userId,
        reason: answer.$1,
        details: answer.$2.isEmpty ? null : answer.$2,
      );
      adminDataChanged();
      if (!mounted) return;
      setState(() => _user = updated);
      showAdminMessage(
        context,
        '${updated.name} was suspended and moved to the Suspended tab.',
      );
    } catch (error) {
      final String? message = adminErrorMessage(error);
      if (message == null) {
        await _sessionEnd.sessionExpired();
      } else if (mounted) {
        showAdminMessage(context, message);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _reactivate() async {
    setState(() => _isSaving = true);
    final ManagedUser? updated = await reactivateAccount(
      context,
      _user,
      source: _source,
      sessionEnd: _sessionEnd,
    );
    if (!mounted) return;
    setState(() {
      if (updated != null) _user = updated;
      _isSaving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ManagedUser user = _user;
    final DateTime? joined = user.joinedAt;
    final DateTime? suspendedAt = user.suspendedAt;
    return AdminShell(
      tab: AdminTab.users,
      title: 'User Details',
      onBack: () => Navigator.of(context).maybePop(),
      hideNavOnPhone: true,
      maxWidth: 720,
      bottomBar: FilledButton(
        onPressed: _isSaving
            ? null
            : user.isSuspended
            ? _reactivate
            : _suspend,
        style: FilledButton.styleFrom(backgroundColor: AppColors.deepBurgundy),
        child: Text(user.isSuspended ? 'Reactivate' : 'Suspend Account'),
      ),
      children: [
        Column(
          children: [
            InitialsAvatar(initials: user.initials, size: 80),
            const SizedBox(height: AppSpacing.sm),
            Text(
              user.name,
              textAlign: TextAlign.center,
              style: AppType.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                AdminChip.role(user.role),
                user.isSuspended
                    ? const AdminChip.suspended()
                    : const AdminChip.active(),
              ],
            ),
          ],
        ),
        AdminFactsCard(
          facts: [
            ('Email', user.email),
            ('Mobile', user.mobile),
            ('City', user.city),
            if (joined != null) ('Joined', adminDate(joined)),
            if (user.role == ManagedRole.reportingUser)
              ('Reports filed', '${user.reportsFiled}'),
            if (user.isSuspended) ...[
              ('Reason', user.suspensionReason ?? ''),
              if (suspendedAt != null) ('Suspended', adminDate(suspendedAt)),
            ],
          ],
        ),
        AdminInfoNote(
          user.isSuspended
              ? 'Reactivating lets this account log in again. Their reports '
                    'were kept.'
              : "Suspending removes access right away. The user's reports "
                    'stay in the system.',
          isGrey: true,
        ),
      ],
    );
  }
}

/// Figma 4.37: a reason is required; details are optional, except for
/// Other.
class _SuspendSheet extends StatefulWidget {
  const _SuspendSheet({required this.user});

  final ManagedUser user;

  @override
  State<_SuspendSheet> createState() => _SuspendSheetState();
}

class _SuspendSheetState extends State<_SuspendSheet> {
  final TextEditingController _details = TextEditingController();
  String? _reason;
  String? _reasonError;
  String? _detailsError;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  void _submit() {
    final String details = _details.text.trim();
    setState(() {
      _reasonError = _reason == null ? 'Choose a reason.' : null;
      _detailsError = _reason == otherSuspensionReason && details.isEmpty
          ? 'Add details for this reason.'
          : null;
    });
    if (_reasonError != null || _detailsError != null) return;
    Navigator.of(context).pop((_reason!, details));
  }

  @override
  Widget build(BuildContext context) {
    return AdminSheetBody(
      title: 'Suspend this account?',
      subtitle: '${widget.user.name} · ${widget.user.email}',
      fields: [
        AdminPickerField(
          label: 'Reason',
          hint: 'Choose a reason',
          value: _reason,
          options: suspensionReasons,
          error: _reasonError,
          onChanged: (reason) => setState(() {
            _reason = reason;
            _reasonError = null;
            _detailsError = null;
          }),
        ),
        AdminNoteField(
          label: 'Details',
          controller: _details,
          hint: 'Add details about this suspension',
          isRequired: _reason == otherSuspensionReason,
          note: _reason == otherSuspensionReason ? null : '(optional)',
          helper:
              'Required when the reason is Other confirmed policy or platform '
              'misuse.',
          error: _detailsError,
        ),
      ],
      actions: [
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: AppColors.deepBurgundy),
          child: const Text('Suspend Account'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
