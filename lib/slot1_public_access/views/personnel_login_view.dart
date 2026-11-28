import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/session/personnel_session_scope.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/page_top_bar.dart';
import '../controllers/personnel_login_controller.dart';
import '../models/account_type.dart';
import 'widgets/login_options.dart';
import 'widgets/login_segments.dart';
import 'widgets/warning_banner.dart';

/// Figma 1.8 Login · Authorized Personnel.
///
/// Frontend only: it does not authenticate anyone.
class PersonnelLoginView extends StatefulWidget {
  const PersonnelLoginView({super.key});

  @override
  State<PersonnelLoginView> createState() => _PersonnelLoginViewState();
}

class _PersonnelLoginViewState extends State<PersonnelLoginView> {
  static const SizedBox _gap = SizedBox(height: 12.66);

  late final PersonnelLoginController _controller;

  /// The app's session. None in some tests.
  PersonnelSession? _session;

  @override
  void initState() {
    super.initState();
    _controller = PersonnelLoginController(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Fills the screen, and scrolls if the screen is too short.
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.screenPadding,
                  8.44,
                  AppConstants.screenPadding,
                  16.88,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageTopBar(title: 'Log in', onBack: _controller.goBack),
                    _gap,
                    Text(
                      'Welcome back',
                      style: AppTextStyles.heading.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    _gap,
                    Text(
                      'Log in with your official agency account.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    _gap,
                    LoginSegments(
                      selected: AccountType.authorizedPersonnel,
                      onSwitch: _controller.switchToReportingUser,
                    ),
                    _gap,
                    _buildForm(),
                    _gap,
                    AppButton(
                      label: 'Log in',
                      backgroundColor: AppColors.deepBurgundy,
                      onPressed: _controller.logIn,
                    ),
                    _gap,
                    const WarningBanner(
                      message:
                          'Personnel accounts are issued by the agency. Access '
                          'is logged and monitored.',
                    ),
                    _gap,
                    // Pushes the last line to the bottom.
                    const Spacer(),
                    _gap,
                    const _NeedAccess(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    // Rebuilds when the password or checkbox changes.
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppTextField(
            label: 'Official email',
            hint: 'j.reyes@agency.gov.ph',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enableSuggestions: false,
          ),
          const SizedBox(height: 10.55),
          AppTextField(
            label: 'Password',
            hint: 'Enter your password',
            textInputAction: TextInputAction.done,
            enableSuggestions: false,
            obscureText: !_controller.isPasswordVisible,
            trailing: _PasswordToggle(
              isVisible: _controller.isPasswordVisible,
              onTap: _controller.togglePassword,
            ),
          ),
          _gap,
          LoginOptions(
            isRemembered: _controller.isRemembered,
            onToggleRemembered: _controller.toggleRemembered,
          ),
        ],
      ),
    );
  }
}

/// Show / Hide link inside the password box.
class _PasswordToggle extends StatelessWidget {
  const _PasswordToggle({required this.isVisible, required this.onTap});

  final bool isVisible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13.92, vertical: 12),
          child: Text(
            isVisible ? 'Hide' : 'Show',
            style: AppTextStyles.label.copyWith(color: AppColors.burgundy),
          ),
        ),
      ),
    );
  }
}

/// "Need access? Contact your administrator".
class _NeedAccess extends StatelessWidget {
  const _NeedAccess();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.22),
      // Wrap moves the second part to a new line if it does not fit.
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 4.22,
        children: [
          Text(
            'Need access?',
            style: AppTextStyles.link.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
          // PLACEHOLDER: Figma has no destination for this yet.
          Text(
            'Contact your administrator',
            textAlign: TextAlign.center,
            style: AppTextStyles.link.copyWith(color: AppColors.burgundy),
          ),
        ],
      ),
    );
  }
}
