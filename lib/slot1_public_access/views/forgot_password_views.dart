import 'package:flutter/material.dart';

import '../../shared/constants/app_spacing.dart';
import '../controllers/forgot_password_controller.dart';
import '../controllers/reset_password_controller.dart';
import 'widgets/auth_page.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/form_banner.dart';
import 'widgets/form_parts.dart';
import 'widgets/password_rule_list.dart';

/// Figma 1.5.1–1.5.4 Forgot Password · Enter Email.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  late final ForgotPasswordController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ForgotPasswordController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => AuthPage(
        title: 'Forgot password',
        onBack: _controller.goBack,
        centerContent: true,
        footer: [
          FooterLink(
            prompt: 'Remembered it?',
            action: 'Log in',
            onTap: _controller.logIn,
          ),
        ],
        children: [
          const AuthHeader(
            title: 'Reset your password',
            subtitle:
                'Enter your registered email address. We will send you a '
                '6-digit verification code.',
          ),
          revealBanner(_controller.banner),
          AuthTextField(
            label: 'Email address',
            controller: _controller.email,
            hint: 'name@gmail.com',
            error: _controller.emailError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            enableSuggestions: false,
            onSubmitted: (_) => _controller.sendCode(),
          ),
          FormButton(
            label: 'Send verification code',
            isLoading: _controller.isBusy,
            onPressed: _controller.sendCode,
          ),
        ],
      ),
    );
  }
}

/// Figma 1.5.8–1.5.11 Reset Password · New Password.
class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  late final ResetPasswordController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ResetPasswordController(
      Navigator.of(context),
      email: widget.email,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => AuthPage(
        title: 'Reset password',
        onBack: _controller.goBack,
        centerContent: true,
        footer: [
          FooterLink(
            prompt: 'Back to',
            action: 'Log in',
            onTap: _controller.logIn,
          ),
        ],
        children: [
          const AuthHeader(
            title: 'Create a new password',
            subtitle: 'Your new password must meet every rule below.',
          ),
          revealBanner(_controller.banner),
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                AuthTextField(
                  label: 'New password',
                  controller: _controller.newPassword,
                  focusNode: _controller.newPasswordFocus,
                  hint: 'Create a password',
                  error: _controller.newError,
                  obscureText: !_controller.isNewVisible,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  trailing: ShowPasswordToggle(
                    isVisible: _controller.isNewVisible,
                    onToggle: _controller.toggleNew,
                    controller: _controller.newPassword,
                    inputFocusNode: _controller.newPasswordFocus,
                  ),
                ),
                AuthTextField(
                  label: 'Confirm new password',
                  controller: _controller.confirmPassword,
                  focusNode: _controller.confirmPasswordFocus,
                  hint: 'Re-enter your password',
                  error: _controller.confirmError,
                  obscureText: !_controller.isConfirmVisible,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onSubmitted: (_) => _controller.resetPassword(),
                  trailing: ShowPasswordToggle(
                    isVisible: _controller.isConfirmVisible,
                    onToggle: _controller.toggleConfirm,
                    controller: _controller.confirmPassword,
                    inputFocusNode: _controller.confirmPasswordFocus,
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller.newPassword,
                  builder: (context, value, _) =>
                      PasswordRuleList(password: value.text),
                ),
              ],
            ),
          ),
          FormButton(
            label: 'Reset password',
            isLoading: _controller.isBusy,
            onPressed: _controller.resetPassword,
          ),
        ],
      ),
    );
  }
}
