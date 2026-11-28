import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/session/personnel_session_scope.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../slot6_access_control_connection_detection/views/widgets/whole_words_text.dart';
import '../controllers/personnel_access_controller.dart';
import '../models/personnel_access_profile.dart';
import 'widgets/action_button.dart';
import 'widgets/logout_confirm_sheet.dart';
import 'widgets/my_access_card.dart';
import 'widgets/personnel_account_card.dart';

/// Figma 5.12 Personnel Access, opened by the Access tab.
///
/// Shows the signed-in person's account and read-only permissions, and logs
/// out after the confirmation sheet (Figma 326:357).
class PersonnelAccessView extends StatefulWidget {
  const PersonnelAccessView({super.key});

  @override
  State<PersonnelAccessView> createState() => _PersonnelAccessViewState();
}

class _PersonnelAccessViewState extends State<PersonnelAccessView> {
  late final PersonnelAccessController _controller;

  /// The app's session. None in some tests.
  PersonnelSession? _session;

  @override
  void initState() {
    super.initState();
    _controller = PersonnelAccessController(
      Navigator.of(context),
      session: () => _session,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = PersonnelSessionScope.maybeOf(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _logOut() =>
      _controller.logOut(confirm: () => LogoutConfirmSheet.show(context));

  @override
  Widget build(BuildContext context) {
    final PersonnelAccessProfile? profile = _controller.profile;

    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.access,
        onSelect: _controller.openTab,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // With very large text, "Personnel" shrinks just enough to
                // stay on one line.
                Semantics(
                  header: true,
                  child: WholeWordsText(
                    'Personnel Access',
                    style: AppTextStyles.personnelTitle.copyWith(
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your account and what your role can do',
                  style: AppTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                if (profile == null)
                  _buildSignedOut()
                else ...[
                  PersonnelAccountCard(account: profile.account),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: Text(
                      'My Access',
                      style: AppTextStyles.itemTitle.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Set by an administrator. You can’t change it here.',
                    style: AppTextStyles.meta.copyWith(
                      height: 15 / 12,
                      color: AppColors.restrictedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  MyAccessCard(
                    allowed: _controller.allowed,
                    restricted: _controller.restricted,
                  ),
                ],
                const SizedBox(height: 16),
                // Figma: white with a Burgundy outline.
                ActionButton(
                  label: 'Log out',
                  kind: ActionKind.exit,
                  onTap: _logOut,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Not in Figma: shown only if no one is signed in, for example when the
  /// page is opened directly.
  Widget _buildSignedOut() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'No one is signed in.',
        textAlign: TextAlign.center,
        style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}
