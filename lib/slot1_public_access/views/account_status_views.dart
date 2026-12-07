import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/forgot_password_controller.dart';
import '../controllers/login_locked_controller.dart';
import '../models/account_options.dart';
import 'widgets/app_card.dart';
import 'widgets/auth_page.dart';
import 'widgets/form_parts.dart';

/// Back to the Welcome screen, closing the pages above it.
void _backToWelcome(BuildContext context) {
  Navigator.of(context).popUntil(
    (route) => route.settings.name == AppRoutes.welcome || route.isFirst,
  );
}

/// Figma 1.2.5 Login Locked: 3 failed attempts, a 15-minute lockout.
class LoginLockedView extends StatefulWidget {
  const LoginLockedView({super.key, required this.until});

  /// When the lock ends, as the server reported it.
  final DateTime? until;

  @override
  State<LoginLockedView> createState() => _LoginLockedViewState();
}

class _LoginLockedViewState extends State<LoginLockedView> {
  late final LoginLockedController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LoginLockedController(
      Navigator.of(context),
      until: widget.until,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StatusPage(
      icon: Icons.lock_outline_rounded,
      title: 'Too many attempts',
      message:
          'Your account is temporarily locked for 15 minutes due to 3 '
          'consecutive failed login attempts.',
      middle: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md - 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.paleBlush,
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Column(
            children: [
              Text(
                'You can try again in',
                textAlign: TextAlign.center,
                style: AppType.label.copyWith(color: AppColors.deepBurgundy),
              ),
              const SizedBox(height: 2),
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => Text(
                  _controller.timeLeft,
                  textAlign: TextAlign.center,
                  style: AppType.countdown.copyWith(
                    color: AppColors.deepBurgundy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      actions: [
        FormButton(
          label: 'Reset password',
          onPressed: _controller.resetPassword,
        ),
        FormButton.outlined(
          label: 'Back to Welcome',
          onPressed: _controller.backToWelcome,
        ),
        FooterLink(
          prompt: 'Need help?',
          action: 'Contact support',
          onTap: () => _showSupport(context),
        ),
      ],
    );
  }
}

/// The prototype cannot send email, so it shows where to write.
void _showSupport(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('Contact the Admin at $supportEmail.')),
    );
}

/// Figma 1.2.6 Account Suspended.
class AccountSuspendedView extends StatelessWidget {
  const AccountSuspendedView({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusPage(
      icon: Icons.lock_outline_rounded,
      title: 'Account suspended',
      message:
          'Your account is suspended, so access is denied. Contact the Admin '
          'through the support email.',
      middle: const [SupportEmailCard()],
      actions: [
        FormButton.outlined(
          label: 'Back to Welcome',
          onPressed: () => _backToWelcome(context),
        ),
      ],
    );
  }
}

/// Figma 1.3.9 Registration Restricted.
/// Figma 1.3.9 Registration Restricted.
class RegistrationRestrictedView extends StatelessWidget {
  const RegistrationRestrictedView({super.key, required this.reason});

  final String reason;

  /// The Admin's reason when the account owner asked for the suspension
  /// (Final Paper). It is an administrative request, not a finding of
  /// misconduct, so the page must not describe it as a restriction.
  static const String userRequestedReason = 'User-requested account suspension';

  bool get _isUserRequested =>
      reason.trim().toLowerCase() == userRequestedReason.toLowerCase();

  @override
  Widget build(BuildContext context) {
    return StatusPage(
      icon: Icons.lock_outline_rounded,
      title: 'Registration unavailable',
      message: _isUserRequested
          ? 'This account was suspended at the account owner\u2019s request, '
                'so a new account cannot be created right now.'
          : 'This account has a confirmed restriction, so a new account cannot '
                'be created right now.',
      middle: [
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reason',
                style: AppType.captionStrong.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                reason,
                style: AppType.bodyStrong.copyWith(
                  color: AppColors.deepBurgundy,
                ),
              ),
            ],
          ),
        ),
        AuthSubtitle(
          _isUserRequested
              ? 'To restore this account or ask about registering again, '
                    'contact the iTracePH Admin.'
              : 'To appeal or request an account eligibility review, contact '
                    'the iTracePH Admin. Registration stays unavailable until '
                    'the Admin resolves the restriction.',
          centered: true,
        ),
        const SupportEmailCard(),
      ],
      actions: [
        FormButton.outlined(
          label: 'Back to Welcome',
          onPressed: () => _backToWelcome(context),
        ),
      ],
    );
  }
}

/// Figma 1.4.5 Account Created.
class AccountCreatedView extends StatelessWidget {
  const AccountCreatedView({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusPage(
      icon: Icons.check_circle_outline_rounded,
      iconColor: AppColors.successGreen,
      iconBackground: AppColors.successTint,
      title: 'Account created',
      message:
          'Your Reporting User account is verified and active. Log in to '
          'start reporting.',
      actions: [
        FormButton(
          label: 'Log in',
          onPressed: () => openLogIn(Navigator.of(context)),
        ),
      ],
    );
  }
}

/// Figma 1.5.12 Password Updated.
class PasswordUpdatedView extends StatelessWidget {
  const PasswordUpdatedView({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusPage(
      icon: Icons.check_circle_outline_rounded,
      iconColor: AppColors.successGreen,
      iconBackground: AppColors.successTint,
      title: 'Password updated',
      message: 'Your password has been reset. Log in with your new password.',
      actions: [
        FormButton(
          label: 'Back to Log in',
          onPressed: () => openLogIn(Navigator.of(context)),
        ),
      ],
    );
  }
}
