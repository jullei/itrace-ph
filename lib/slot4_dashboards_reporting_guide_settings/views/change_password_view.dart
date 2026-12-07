import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/utils/reporting_tabs.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../slot1_public_access/models/banner_message.dart';
import '../../slot1_public_access/views/widgets/auth_page.dart';
import '../../slot1_public_access/views/widgets/auth_text_field.dart';
import '../../slot1_public_access/views/widgets/form_banner.dart';
import '../../slot1_public_access/views/widgets/form_parts.dart';
import '../../slot1_public_access/views/widgets/otp_code_input.dart';
import '../../slot1_public_access/views/widgets/password_rule_list.dart';
import '../controllers/change_password_controller.dart';
import '../services/password_change_service.dart';
import 'widgets/slot4_page.dart';

/// Figma 4.19 Verify code, 4.20 New password and 4.21 Password updated
/// (Final Paper 2.3.4.3).
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key, required this.email, this.service});

  /// The registered email the code goes to.
  final String email;

  /// Replaces the app's service, for tests.
  final PasswordChangeService? service;

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  late final ChangePasswordController _controller;
  final FocusNode _codeFocus = FocusNode();
  final FocusNode _newFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = ChangePasswordController(
      Navigator.of(context),
      email: widget.email,
      service: widget.service,
    );
    _controller.start();
  }

  @override
  void dispose() {
    _controller.dispose();
    _codeFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => switch (_controller.stage) {
        ChangePasswordStage.code => _code(),
        ChangePasswordStage.newPassword => _newPassword(),
        ChangePasswordStage.done => _done(),
      },
    );
  }

  /// Figma 4.19.
  Widget _code() {
    final ChangePasswordController c = _controller;
    return Slot4Page(
      title: 'Change Password',
      onBack: c.backToProfile,
      railTab: ReportingTab.profile,
      onRailTab: ReportingTabs(Navigator.of(context)).open,
      wideMaxWidth: 640,
      wideCard: true,
      gap: AppSpacing.lg,
      footer: [
        c.isExpired
            ? FormButton(
                label: 'Request a new code',
                isLoading: c.isSending,
                onPressed: c.requestNewCode,
              )
            : FormButton(
                label: 'Verify',
                isLoading: c.isBusy,
                onPressed: c.canVerify ? c.verify : null,
              ),
      ],
      children: [
        const HeroIcon(icon: Icons.mail_outline_rounded, size: 64),
        AuthHeader(
          title: 'Enter the 6-digit code',
          subtitle: 'We sent a code to ${c.sentTo}.\nIt expires in 5 minutes.',
          centered: true,
        ),
        revealBanner(c.isExpired ? null : c.notice),
        OtpCodeInput(
          controller: c.code,
          focusNode: _codeFocus,
          enabled: !c.isExpired,
          onSubmitted: (_) => c.verify(),
          look: c.isExpired
              ? OtpBoxesLook.expired
              : c.codeError != null
              ? OtpBoxesLook.error
              : OtpBoxesLook.normal,
        ),
        if (c.isExpired)
          const FormBanner(
            message: BannerMessage.warning(
              'This code has expired. Codes are valid for 5 minutes. '
              'Request a new one to continue.',
            ),
          )
        else ...[
          AnimatedReveal(
            child: c.codeError == null
                ? null
                : Text(
                    c.codeError!,
                    key: ValueKey<String>(c.codeError!),
                    textAlign: TextAlign.center,
                    style: AppType.caption.copyWith(
                      color: AppColors.deepBurgundy,
                    ),
                  ),
          ),
          _resendLine(),
        ],
      ],
    );
  }

  /// "Didn't get it? Resend code in 00:32", then a Resend code link.
  Widget _resendLine() {
    final ChangePasswordController c = _controller;
    final TextStyle muted = AppType.body.copyWith(
      color: AppColors.textMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (c.isWaitingToResend) {
      return Text(
        "Didn't get it? Resend code in ${c.resendTimeLeft}",
        textAlign: TextAlign.center,
        style: muted,
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text("Didn't get it? ", style: muted),
        TextButton(
          onPressed: c.isSending ? null : c.resend,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.burgundy,
            minimumSize: const Size(48, 40),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            textStyle: AppType.bodyStrong,
          ),
          child: const Text('Resend code'),
        ),
      ],
    );
  }

  /// Figma 4.20.
  Widget _newPassword() {
    final ChangePasswordController c = _controller;
    return Slot4Page(
      title: 'Change Password',
      onBack: c.backToProfile,
      railTab: ReportingTab.profile,
      onRailTab: ReportingTabs(Navigator.of(context)).open,
      wideMaxWidth: 640,
      wideCard: true,
      gap: AppSpacing.lg,
      footer: [
        FormButton(
          label: 'Update password',
          isLoading: c.isBusy,
          onPressed: c.canUpdate ? c.update : null,
        ),
      ],
      children: [
        const AuthHeader(
          title: 'Create a new password',
          subtitle: "Use a password you haven't used for iTracePH before.",
        ),
        revealBanner(c.banner),
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              AuthTextField(
                label: 'New password',
                controller: c.newPassword,
                focusNode: _newFocus,
                hint: 'Create a password',
                error: c.newError,
                obscureText: !c.isNewVisible,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                trailing: _eye(
                  c.isNewVisible,
                  c.toggleNew,
                  c.newPassword,
                  _newFocus,
                ),
              ),
              AuthTextField(
                label: 'Confirm new password',
                controller: c.confirmPassword,
                focusNode: _confirmFocus,
                hint: 'Re-enter your password',
                error: c.confirmError,
                obscureText: !c.isConfirmVisible,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: (_) => c.update(),
                trailing: _eye(
                  c.isConfirmVisible,
                  c.toggleConfirm,
                  c.confirmPassword,
                  _confirmFocus,
                ),
              ),
              PasswordRuleList(password: c.newPassword.text),
            ],
          ),
        ),
      ],
    );
  }

  /// The eye at the end of a password box (Figma 4.20). The cursor stays in
  /// the box, so Backspace and Delete keep working after it is tapped.
  Widget _eye(
    bool isVisible,
    VoidCallback onTap,
    TextEditingController controller,
    FocusNode focusNode,
  ) => ShowPasswordToggle(
    asIcon: true,
    isVisible: isVisible,
    onToggle: onTap,
    controller: controller,
    inputFocusNode: focusNode,
  );

  /// Figma 4.21.
  Widget _done() {
    return StatusPage(
      icon: Icons.check_rounded,
      iconColor: AppColors.successGreen,
      iconBackground: AppColors.successTint,
      title: 'Password updated',
      message:
          "You're still logged in. Use your new password the next time you "
          'log in.',
      actions: [
        FormButton(
          label: 'Back to Profile',
          onPressed: _controller.backToProfile,
        ),
      ],
    );
  }
}
