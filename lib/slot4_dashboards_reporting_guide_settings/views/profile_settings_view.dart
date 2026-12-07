import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../slot1_public_access/models/account_options.dart';
import '../../slot1_public_access/views/widgets/auth_page.dart';
import '../controllers/profile_settings_controller.dart';
import '../models/reporting_profile.dart';
import '../services/reporting_profile_source.dart';
import 'widgets/profile_parts.dart';
import 'widgets/slot4_page.dart';

/// Figma 4.13 Profile & Settings, 4.17 saved confirmation and 4.22 Log out
/// confirmation (Final Paper 2.3.4.3).
class ProfileSettingsView extends StatefulWidget {
  const ProfileSettingsView({super.key, this.source});

  /// Replaces the app's data source, for tests.
  final ReportingProfileSource? source;

  @override
  State<ProfileSettingsView> createState() => _ProfileSettingsViewState();
}

class _ProfileSettingsViewState extends State<ProfileSettingsView> {
  late final ProfileSettingsController _controller;

  static const Duration _step = Duration(milliseconds: 60);

  @override
  void initState() {
    super.initState();
    _controller = ProfileSettingsController(
      Navigator.of(context),
      source: widget.source,
      onMessage: _showMessage,
    );
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmLogOut() => ConfirmSheet.show(
    context,
    icon: Icons.logout_rounded,
    title: 'Log out?',
    message:
        'You will return to the Welcome screen. Your reports stay saved to '
        'your account.',
    confirmLabel: 'Confirm Logout',
    cancelLabel: 'Cancel',
    confirmColor: AppColors.burgundy,
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final ReportingProfile? profile = _controller.profile;
        final List<Widget>? content = _controller.state == ProfileLoad.loaded
            ? _content(profile!)
            : null;
        return Slot4Page(
          gap: AppSpacing.lg,
          railTab: ReportingTab.profile,
          onRailTab: _controller.selectTab,
          wideTitle: 'Profile & Settings',
          wideMaxWidth: 1000,
          // Wide windows: the profile card across the top, then Account and
          // Help beside Notification preferences and Log out.
          wideBody: content == null
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xl,
                  children: [
                    content[0],
                    Slot4Columns(
                      left: [content[1], content[3]],
                      right: [content[2], content[4]],
                      leftFlex: 1,
                      rightFlex: 1,
                    ),
                  ],
                ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          bottomNavigationBar: ReportingBottomNav(
            selectedTab: ReportingTab.profile,
            onSelected: _controller.selectTab,
          ),
          children: [
            if (!Slot4Breakpoints.isWide(context))
            Semantics(
              header: true,
              child: Text(
                'Profile & Settings',
                style: AppType.headline.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ),
            ...switch (_controller.state) {
              ProfileLoad.loading => [
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              ProfileLoad.failed => [
                ProfileLoadError(onRetry: _controller.retry),
              ],
              ProfileLoad.loaded => content!,
            },
          ],
        );
      },
    );
  }

  List<Widget> _content(ReportingProfile profile) {
    return [
      Entrance(
        child: ProfileHeaderCard(
          initials: profile.initials,
          name: profile.name,
          email: profile.email,
          roleLabel: profile.roleLabel,
        ),
      ),
      Entrance(
        delay: _step,
        child: _section('Account', [
          SettingsRow(
            icon: Icons.person_outline_rounded,
            title: 'Personal information',
            trailing: const SettingsChevron(),
            onTap: _controller.openPersonalInformation,
          ),
          SettingsRow(
            icon: Icons.mail_outline_rounded,
            title: 'Email',
            trailing: profile.isEmailVerified
                ? const VerifiedEmailBadge()
                : null,
          ),
          SettingsRow(
            icon: Icons.key_outlined,
            title: 'Change password',
            trailing: const SettingsChevron(),
            onTap: _controller.openChangePassword,
          ),
        ]),
      ),
      Entrance(
        delay: _step * 2,
        child: _section(
          'Notification preferences',
          [
            SettingsSwitchRow(
              icon: Icons.notifications_none_rounded,
              title: 'Push notifications',
              value: profile.pushNotifications,
              onChanged: _controller.setPushNotifications,
            ),
            SettingsSwitchRow(
              icon: Icons.mail_outline_rounded,
              title: 'Email notifications',
              value: profile.emailNotifications,
              onChanged: _controller.setEmailNotifications,
            ),
          ],
          note:
              'Status updates always appear in your in-app Notifications, '
              'even with these off.',
        ),
      ),
      Entrance(
        delay: _step * 3,
        child: _section(
          'Help & account concerns',
          [
            SettingsRow(
              icon: Icons.menu_book_outlined,
              title: 'Reporting guide',
              trailing: const SettingsChevron(),
              onTap: _controller.openGuide,
            ),
            SettingsRow(
              icon: Icons.help_outline_rounded,
              title: 'Contact support',
              subtitle: supportEmail,
              onTap: _controller.contactSupport,
            ),
          ],
          note:
              'To delete or suspend your account, contact the Admin through '
              'the support email.',
        ),
      ),
      Entrance(
        delay: _step * 4,
        child: OutlinedButton.icon(
          onPressed: _controller.isLoggingOut
              ? null
              : () => _controller.logOut(confirm: _confirmLogOut),
          icon: _controller.isLoggingOut
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout_rounded, size: 20),
          label: const Text('Log out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.burgundy,
            side: const BorderSide(color: AppColors.burgundy, width: 1.5),
          ),
        ),
      ),
    ];
  }

  Widget _section(String title, List<Widget> rows, {String? note}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionLabel(title),
        const SizedBox(height: AppSpacing.xs),
        SettingsGroup(children: rows),
        if (note != null) ...[
          const SizedBox(height: AppSpacing.xs),
          SettingsNote(note),
        ],
      ],
    );
  }
}
