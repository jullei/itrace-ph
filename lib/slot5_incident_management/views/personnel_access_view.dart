import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/session/personnel_session_scope.dart';
import '../../shared/widgets/logout_controls.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../slot6_access_control_connection_detection/views/widgets/whole_words_text.dart';
import '../controllers/personnel_access_controller.dart';
import '../models/personnel_access_profile.dart';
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

    return PersonnelScaffold(
      selectedTab: PersonnelTab.access,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            PersonnelContentWidth.topPaddingOf(context, phone: 8),
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            wide: true,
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    // Figma: white with a Burgundy outline.
                    final Widget logOut = LogoutButton(onPressed: _logOut);
                    if (profile == null) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSignedOut(),
                          const SizedBox(height: 16),
                          logOut,
                        ],
                      );
                    }
                    final Widget accessHeading = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _buildMyAccessHeading(),
                    );
                    // Wider pages (and text that is not very large): the
                    // account in one row, then My Access with allowed and
                    // restricted side by side, then Log out centered.
                    final bool isWide =
                        constraints.maxWidth >= 840 &&
                        MediaQuery.textScalerOf(context).scale(1) <= 1.5;
                    final Widget account = PersonnelAccountCard(
                      account: profile.account,
                      isHorizontal: isWide,
                    );
                    final Widget accessCard = MyAccessCard(
                      allowed: _controller.allowed,
                      restricted: _controller.restricted,
                      isSideBySide: isWide,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        account,
                        SizedBox(height: isWide ? 24 : 14),
                        accessHeading,
                        accessCard,
                        // Log out last, as in Figma. Wider pages: centered,
                        // as wide as the Admin's buttons.
                        SizedBox(height: isWide ? 24 : 16),
                        if (isWide)
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: logOut,
                            ),
                          )
                        else
                          logOut,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The My Access heading and its note.
  List<Widget> _buildMyAccessHeading() => [
    Semantics(
      header: true,
      child: Text(
        'My Access',
        style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
      ),
    ),
    const SizedBox(height: 2),
    Text(
      'Set by Admin. You can’t change it here.',
      style: AppTextStyles.meta.copyWith(
        height: 15 / 12,
        color: AppColors.restrictedText,
      ),
    ),
    const SizedBox(height: 8),
  ];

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
