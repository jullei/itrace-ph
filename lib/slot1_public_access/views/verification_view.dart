import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_motion.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/verification_controller.dart';
import '../models/account.dart';
import '../models/banner_message.dart';
import 'widgets/auth_page.dart';
import 'widgets/form_banner.dart';
import 'widgets/form_parts.dart';
import 'widgets/otp_code_input.dart';

/// The 6-digit code screen: Verify your account (Figma 1.4.1–1.4.6) and
/// Forgot Password · Verify code (Figma 1.5.5–1.5.7).
class VerificationView extends StatefulWidget {
  const VerificationView.registration({
    super.key,
    required RegistrationDetails this.details,
  }) : purpose = VerificationPurpose.registration,
       email = null;

  const VerificationView.passwordReset({super.key, required String this.email})
    : purpose = VerificationPurpose.passwordReset,
      details = null;

  final VerificationPurpose purpose;
  final RegistrationDetails? details;
  final String? email;

  @override
  State<VerificationView> createState() => _VerificationViewState();
}

class _VerificationViewState extends State<VerificationView> {
  late final VerificationController _controller;
  final FocusNode _codeFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final RegistrationDetails? details = widget.details;
    _controller = VerificationController(
      Navigator.of(context),
      purpose: widget.purpose,
      email: details?.email ?? widget.email ?? '',
      contactNumber: details?.contactNumber,
      details: details,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _verify() {
    if (!_controller.canVerify) return;
    _controller.verify();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => _controller.isRegistration
          ? _registration()
          : _passwordReset(),
    );
  }

  /// Figma 1.4.
  Widget _registration() {
    final VerificationController c = _controller;
    final bool isSms = c.channel == CodeChannel.sms;

    return AuthPage(
      title: 'Verify your account',
      onBack: c.goBack,
      gap: AppSpacing.lg,
      footer: [
        c.isExpired
            ? FormButton(label: 'Send a new code', onPressed: c.requestNewCode)
            : FormButton(
                label: 'Verify',
                isLoading: c.isBusy,
                onPressed: c.canVerify ? _verify : null,
              ),
        isSms
            ? FooterLink(
                prompt: 'Prefer email?',
                action: 'Use email instead',
                isEnabled: !c.isWaitingToResend,
                onTap: c.switchChannel,
              )
            : FooterLink(
                prompt: 'Wrong email?',
                action: 'Change it',
                onTap: c.changeEmail,
              ),
      ],
      children: [
        _header(
          isSms ? Icons.smartphone_rounded : Icons.mail_outline_rounded,
        ),
        revealBanner(c.isExpired ? null : c.notice),
        _codeBoxes(),
        ..._status(
          expired: const [
            FormBanner(
              message: BannerMessage.danger(
                'This code has expired. Request a new one.',
              ),
            ),
          ],
          expiredNote: 'You can request a new code now.',
        ),
        // Figma shows this reminder with the email code only.
        AnimatedReveal(
          child: c.isExpired || isSms
              ? null
              : const FormBanner(
                  message: BannerMessage.warning(
                    'Never share this code with anyone, even if they claim to '
                    'be from iTracePH.',
                  ),
                ),
        ),
        // Only when codes can be sent by SMS on this backend.
        if (c.canSwitchChannel) _channelSwitch(),
      ],
    );
  }

  /// Figma 1.5.5–1.5.7.
  Widget _passwordReset() {
    final VerificationController c = _controller;

    return AuthPage(
      title: 'Verify code',
      onBack: c.goBack,
      gap: AppSpacing.lg,
      footer: [
        c.isExpired
            ? FormButton(
                label: 'Request a new code',
                onPressed: c.requestNewCode,
              )
            : FormButton(
                label: 'Verify code',
                isLoading: c.isBusy,
                onPressed: c.canVerify ? _verify : null,
              ),
        FooterLink(
          prompt: 'Wrong email?',
          action: 'Change it',
          onTap: c.changeEmail,
        ),
      ],
      children: [
        _header(Icons.mail_outline_rounded),
        revealBanner(c.isExpired ? null : c.notice),
        _codeBoxes(),
        ..._status(
          expired: const [
            FormBanner(
              message: BannerMessage.warning(
                'This code has expired. Codes are valid for 5 minutes. '
                'Request a new one to continue.',
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// The icon, "Enter the 6-digit code" and where it was sent.
  Widget _header(IconData icon) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: AppMotion.medium,
          child: HeroIcon(key: ValueKey<IconData>(icon), icon: icon, size: 64),
        ),
        const SizedBox(height: AppSpacing.md),
        AuthHeader(
          title: 'Enter the 6-digit code',
          subtitle: 'We sent a code to ${_controller.sentTo}',
          centered: true,
        ),
      ],
    );
  }

  Widget _codeBoxes() {
    final VerificationController c = _controller;
    return OtpCodeInput(
      controller: c.code,
      focusNode: _codeFocus,
      enabled: !c.isExpired,
      onSubmitted: (_) => _verify(),
      look: c.isExpired
          ? OtpBoxesLook.expired
          : c.codeError != null
          ? OtpBoxesLook.error
          : OtpBoxesLook.normal,
    );
  }

  /// Below the boxes: the time left (or the error in its place) and the
  /// Resend button, or once the code expired, [expired] and [expiredNote].
  List<Widget> _status({
    required List<Widget> expired,
    String? expiredNote,
  }) {
    final VerificationController c = _controller;
    final String? wait = c.waitMessage;
    return [
      FadeSwitcher(
        child: c.isExpired
            ? Column(
                key: const ValueKey<String>('expired'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  ...expired,
                  if (expiredNote != null)
                    _note(expiredNote, AppColors.textMuted),
                ],
              )
            : Column(
                key: const ValueKey<String>('waiting'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  _codeStatus(),
                  ResendButton(
                    label: c.isWaitingToResend
                        ? 'Resend code in ${c.resendTimeLeft}'
                        : 'Resend code',
                    isWaiting: c.isWaitingToResend,
                    onTap: c.resend,
                  ),
                ],
              ),
      ),
      AnimatedReveal(
        child: c.isExpired || wait == null
            ? null
            : _note(wait, AppColors.deepBurgundy),
      ),
    ];
  }

  /// The time left, or the error in its place (Figma 1.4.2).
  Widget _codeStatus() {
    final String? error = _controller.codeError;
    return AnimatedSwitcher(
      duration: AppMotion.fast,
      child: error != null
          ? _note(error, AppColors.deepBurgundy)
          : _note(
              'Code is valid for 5 minutes · expires in ${_controller.timeLeft}',
              AppColors.textMuted,
              key: const ValueKey<String>('time'),
            ),
    );
  }

  /// "use SMS instead" / "use Email instead" (Figma 1.4.1 and 1.4.5). The
/// one-minute wait is shared with Resend and shown only there.
  Widget _channelSwitch() {
    final VerificationController c = _controller;
    final String label = c.channel == CodeChannel.email
        ? 'use SMS instead'
        : 'use Email instead';
    final bool isWaiting = c.isWaitingToResend;

    return Center(
      child: Semantics(
        button: true,
        enabled: !isWaiting,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          onTap: isWaiting ? null : c.switchChannel,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Text(
            label,
              textAlign: TextAlign.center,
              style: AppType.captionStrong.copyWith(
                color: isWaiting ? AppColors.stoneGrey : AppColors.burgundy,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _note(String text, Color color, {Key? key}) {
    return Text(
      text,
      key: key ?? ValueKey<String>(text),
      textAlign: TextAlign.center,
      style: AppType.caption.copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
