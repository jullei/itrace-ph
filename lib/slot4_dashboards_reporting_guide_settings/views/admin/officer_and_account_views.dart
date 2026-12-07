import 'package:flutter/material.dart';

import '../../../app/app_routes.dart';
import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../slot1_public_access/models/account_options.dart';
import '../../../slot1_public_access/utils/grouped_digits_formatter.dart';
import '../../../slot1_public_access/views/widgets/auth_text_field.dart';
import '../../controllers/admin_controllers.dart';
import '../../models/admin_models.dart';
import '../../services/admin_source.dart';
import '../widgets/dashboard_parts.dart';
import '../widgets/profile_parts.dart';
import 'admin_parts.dart';
import 'admin_shell.dart';
import 'second_screening_views.dart' show AdminGrid;

const String _allCities = 'All NCR cities';

/// Figma 4.39 Officer Accounts (Final Paper 2.3.4.4.4): every Authorized
/// Officer with the assigned NCR city, a city filter and Add officer.
class OfficerAccountsView extends StatefulWidget {
  const OfficerAccountsView({super.key, this.source});

  final AdminSource? source;

  @override
  State<OfficerAccountsView> createState() => _OfficerAccountsViewState();
}

class _OfficerAccountsViewState extends State<OfficerAccountsView> {
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late final AdminLoader<List<OfficerAccount>> _loader = AdminLoader(
    (widget.source ?? adminSource).officers,
    onSessionExpired: _sessionEnd.sessionExpired,
  );
  String? _city;

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _pickCity() async {
    final String? picked = await OptionSheet.show(
      context,
      title: 'Filter by city',
      options: const [_allCities, ...ncrCities],
      current: _city ?? _allCities,
    );
    if (picked != null && mounted) {
      setState(() => _city = picked == _allCities ? null : picked);
    }
  }

  Future<void> _add() async {
    final Object? result = await Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminAddOfficer);
    if (!mounted) return;
    if (result is AddedOfficer) {
      showAdminMessage(
        context,
        result.isEmailSent
            ? 'Officer account created. ${result.officer.email} will get an '
                  'email to set a password.'
            : 'Officer account created, but the set-password email could not '
                  'be sent. The officer can use Forgot password on the Log In '
                  'page.',
      );
    }
    await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final List<OfficerAccount> all = _loader.data ?? const [];
        final List<OfficerAccount> shown = officersIn(all, _city);
        final bool isWide = AdminBreakpoints.isWide(context);
        final Widget addButton = FilledButton.icon(
          onPressed: _add,
          icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
          label: const Text('Add officer'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
        );
        final Widget filter = OutlinedButton.icon(
          onPressed: _pickCity,
          icon: const Icon(Icons.filter_list_rounded, size: 20),
          label: Text(_city ?? _allCities, overflow: TextOverflow.ellipsis),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            foregroundColor: AppColors.textDark,
            side: const BorderSide(color: AppColors.softGrey),
          ),
        );
        return AdminShell(
          tab: AdminTab.officers,
          title: 'Officer Accounts',
          subtitle: _loader.data == null
              ? 'Authorized Officers · NCR'
              : '${all.length} Authorized '
                    '${all.length == 1 ? 'Officer' : 'Officers'} · NCR',
          onBack: Navigator.of(context).canPop()
              ? () => Navigator.of(context).maybePop()
              : null,
          trailing: isWide ? addButton : null,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                if (isWide)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: filter,
                  )
                else ...[
                  Expanded(child: filter),
                  addButton,
                ],
              ],
            ),
            ...switch (_loader.state) {
              AdminLoad.loading => const [AdminLoading()],
              AdminLoad.failed => [AdminLoadError(onRetry: _loader.load)],
              AdminLoad.loaded => [
                if (shown.isEmpty)
                  AdminEmpty(
                    icon: Icons.manage_accounts_outlined,
                    title: _city == null
                        ? 'No Authorized Officers yet.'
                        : 'No officers assigned to $_city.',
                    message: 'Select Add officer to create one.',
                  )
                else if (AdminBreakpoints.isExpanded(context))
                  _OfficerTable(officers: shown)
                else
                  AdminGrid(
                    minWidth: 340,
                    children: [
                      for (final OfficerAccount officer in shown)
                        _OfficerCard(officer: officer),
                    ],
                  ),
              ],
            },
          ],
        );
      },
    );
  }
}

class _OfficerCard extends StatelessWidget {
  const _OfficerCard({required this.officer});

  final OfficerAccount officer;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminPerson(
                  initials: officer.initials,
                  name: officer.name,
                  detail: officer.email,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.burgundy,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      officer.city,
                      style: AppType.small.copyWith(color: AppColors.burgundy),
                    ),
                  ],
                ),
              ],
            ),
          ),
          officer.isActive
              ? const AdminChip.active()
              : const AdminChip.suspended(),
        ],
      ),
    );
  }
}

class _OfficerTable extends StatelessWidget {
  const _OfficerTable({required this.officers});

  final List<OfficerAccount> officers;

  @override
  Widget build(BuildContext context) {
    final TextStyle cell = AppType.small.copyWith(color: AppColors.textDark);
    return AdminTable(
      columns: const ['Name', 'Official email', 'Mobile', 'Assigned city', 'Status'],
      flex: const [4, 5, 3, 3, 2],
      rows: [
        for (final OfficerAccount officer in officers)
          AdminTableRow(
            cells: [
              AdminPerson(initials: officer.initials, name: officer.name),
              Text(officer.email, style: cell, overflow: TextOverflow.ellipsis),
              Text(mobileLabel(officer.contactNumber), style: cell),
              Text(officer.city, style: cell),
              officer.isActive
                  ? const AdminChip.active()
                  : const AdminChip.suspended(),
            ],
          ),
      ],
    );
  }
}

/// Figma 4.40 Add Officer and 4.41 the city list. The role is always
/// Authorized Officer; the officer sets a password from an email.
class AddOfficerView extends StatefulWidget {
  const AddOfficerView({super.key, this.source});

  final AdminSource? source;

  @override
  State<AddOfficerView> createState() => _AddOfficerViewState();
}

class _AddOfficerViewState extends State<AddOfficerView> {
  late final AddOfficerForm _form = AddOfficerForm(source: widget.source);
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    try {
      final AddedOfficer? added = await _form.submit();
      if (added == null) return;
      adminDataChanged();
      if (mounted) Navigator.of(context).pop(added);
    } catch (error) {
      final String? message = adminErrorMessage(error);
      if (message == null) {
        await _sessionEnd.sessionExpired();
      } else if (mounted) {
        showAdminMessage(context, message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) {
        return AdminShell(
          tab: AdminTab.officers,
          title: 'Add Officer',
          onBack: () => Navigator.of(context).maybePop(),
          hideNavOnPhone: true,
          maxWidth: 640,
          bottomBar: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: _form.isSaving ? null : _create,
                child: _form.isSaving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create Officer Account'),
              ),
              OutlinedButton(
                onPressed: _form.isSaving
                    ? null
                    : () => Navigator.of(context).maybePop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
          children: [
            AuthTextField(
              label: 'Full name',
              isRequired: true,
              controller: _form.fullName,
              hint: 'e.g. Carla Navarro',
              error: _form.errorOf(OfficerField.fullName),
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
            ),
            AuthTextField(
              label: 'Official email',
              isRequired: true,
              controller: _form.email,
              hint: 'name@pnp.gov.ph',
              error: _form.errorOf(OfficerField.email),
              keyboardType: TextInputType.emailAddress,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
            ),
            AuthTextField(
              label: 'Mobile number',
              isRequired: true,
              controller: _form.contactNumber,
              hint: '0917 000 0000',
              error: _form.errorOf(OfficerField.contactNumber),
              keyboardType: TextInputType.phone,
              inputFormatters: [GroupedDigitsFormatter.contactNumber()],
              textInputAction: TextInputAction.done,
            ),
            AdminPickerField(
              label: 'Assigned city (within NCR)',
              hint: 'Choose a city',
              value: _form.city,
              options: ncrCities,
              error: _form.errorOf(OfficerField.city),
              onChanged: _form.selectCity,
            ),
            const LockedField(label: 'Role', value: 'Authorized Officer'),
            const AdminInfoNote(
              "For police personnel of the assigned city's station. The "
              'officer gets an email to set a password. They see full '
              'reports from their assigned city and a limited view of '
              'verified reports from other NCR cities.',
            ),
          ],
        );
      },
    );
  }
}

/// Figma 4.42 Admin Account and Log out (Final Paper 2.3.4.4.5). Your
/// access is read-only.
class AdminAccountView extends StatefulWidget {
  const AdminAccountView({super.key, this.source});

  final AdminSource? source;

  @override
  State<AdminAccountView> createState() => _AdminAccountViewState();
}

class _AdminAccountViewState extends State<AdminAccountView> {
  late final AdminSessionEnd _sessionEnd = AdminSessionEnd(
    Navigator.of(context),
  );
  late final AdminLoader<AdminAccount> _loader = AdminLoader(
    (widget.source ?? adminSource).account,
    onSessionExpired: _sessionEnd.sessionExpired,
  );

  static const List<String> _access = [
    'Final review of officer-verified reports',
    'Manage user accounts (suspend / reactivate)',
    'Add officers and assign NCR cities',
  ];

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _logOut() async {
    final bool confirmed = await AdminConfirm.show(
      context,
      icon: Icons.logout_rounded,
      title: 'Log out of iTracePH?',
      message:
          "You'll return to the Log In page. Your session also ends after "
          '15 minutes.',
      confirmLabel: 'Confirm Logout',
    );
    if (confirmed) await _sessionEnd.logOut();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final AdminAccount? account = _loader.data;
        return AdminShell(
          tab: AdminTab.account,
          title: 'Account',
          maxWidth: 640,
          gap: AppSpacing.lg,
          children: [
            switch (_loader.state) {
              AdminLoad.loading => const AdminLoading(),
              AdminLoad.failed => AdminLoadError(onRetry: _loader.load),
              AdminLoad.loaded => ProfileHeaderCard(
                initials: account!.initials,
                name: account.title,
                email: account.email,
                roleLabel: 'Admin',
              ),
            },
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                const SettingsSectionLabel('Your access'),
                Slot4Card(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      for (final String item in _access)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: AppColors.textDark,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  item,
                                  style: AppType.body.copyWith(
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: _logOut,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log out'),
            ),
          ],
        );
      },
    );
  }
}
