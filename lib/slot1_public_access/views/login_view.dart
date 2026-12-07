import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/session/personnel_session.dart';
import '../../shared/session/personnel_session_scope.dart';
import '../controllers/login_controller.dart';
import 'widgets/auth_page.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/form_banner.dart';
import 'widgets/form_parts.dart';

/// Figma 1.2 Log In, one page for every role.
class LoginView extends StatefulWidget {
  const LoginView({super.key, this.sessionExpired = false});

  /// Shows "Your session has expired" (Figma 1.2.7).
  final bool sessionExpired;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final LoginController _controller;

  /// The app's personnel session. None in some tests.
  PersonnelSession? _session;

  @override
  void initState() {
    super.initState();
    _controller = LoginController(
      Navigator.of(context),
      sessionExpired: widget.sessionExpired,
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

  void _logIn() {
    FocusManager.instance.primaryFocus?.unfocus();
    _controller.logIn();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => AuthPage(
        title: 'Log in',
        onBack: _controller.goBack,
        centerContent: true,
        footer: [
          FooterLink(
            prompt: "Don't have an account?",
            action: 'Register',
            onTap: _controller.register,
          ),
        ],
        children: [
          const AuthHeader(
            title: 'Welcome back',
            subtitle: 'Log in with your registered email and password.',
          ),
          revealBanner(_controller.banner),
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                AuthTextField(
                  label: 'Email address',
                  controller: _controller.email,
                  hint: 'name@gmail.com',
                  error: _controller.emailError,
                  highlighted: _controller.emailHighlighted,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.email,
                    AutofillHints.username,
                  ],
                  enableSuggestions: false,
                ),
                AuthTextField(
                  label: 'Password',
                  controller: _controller.password,
                  focusNode: _controller.passwordFocus,
                  hint: 'Enter your password',
                  error: _controller.passwordError,
                  highlighted: _controller.passwordHighlighted,
                  obscureText: !_controller.isPasswordVisible,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _logIn(),
                  trailing: ShowPasswordToggle(
                    isVisible: _controller.isPasswordVisible,
                    onToggle: _controller.togglePassword,
                    controller: _controller.password,
                    inputFocusNode: _controller.passwordFocus,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              Center(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    onTap: _controller.forgotPassword,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: Text(
                        'Forgot password?',
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.burgundy,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              FormButton(
                label: 'Log in',
                isLoading: _controller.isBusy,
                onPressed: _logIn,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
