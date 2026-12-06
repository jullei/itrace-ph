import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/welcome_controller.dart';
import 'widgets/auth_page.dart';
import 'widgets/form_parts.dart';
import 'widgets/itrace_logo.dart';

/// Figma 1.1.2 Welcome.
class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key});

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView> {
  late final WelcomeController _controller;

  static const Duration _step = Duration(milliseconds: 70);

  @override
  void initState() {
    super.initState();
    _controller = WelcomeController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    // A page of three choices: it stays still (AuthPage.fixed).
    return AuthPage(
      fixed: true,
      gap: AppSpacing.lg,
      footer: [
        Entrance(
          delay: _step * 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              FormButton(label: 'Log in', onPressed: _controller.logIn),
              FormButton.outlined(
                label: 'Create an account',
                onPressed: _controller.createAccount,
              ),
              _GuestLink(onTap: _controller.continueAsGuest),
            ],
          ),
        ),
      ],
      children: [
        const Entrance(child: _Brand()),
        const Entrance(delay: _step, child: _Illustration()),
        Entrance(
          delay: _step * 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Report scams safely.\nTrace incidents together.',
                style: AppType.headline.copyWith(color: AppColors.textDark),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Submit reports, provide supporting evidence, and monitor '
                'their status as authorities review and investigate related '
                'incidents.',
                style: AppType.body.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The logo and app name at the top.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          const ITraceLogo(size: 36),
          const SizedBox(width: AppSpacing.xs + 2),
          // Shrinks only if very large text would not fit. Never breaks.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppConstants.brandName,
                style: AppType.titleSmall.copyWith(color: AppColors.textDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The illustration card. Figma keeps the artwork as a placeholder, so this
/// shows the app's purpose with an icon until the artwork exists.
class _Illustration extends StatelessWidget {
  const _Illustration();

  /// Screens shorter than this get a shorter card, so Welcome fits small
  /// phones without scrolling.
  static const double _shortScreen = 700;

  @override
  Widget build(BuildContext context) {
    final bool isShort = MediaQuery.sizeOf(context).height < _shortScreen;
    return Container(
      constraints: BoxConstraints(minHeight: isShort ? 140 : 200),
      padding: const EdgeInsets.all(AppSpacing.lg),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeroIcon(
            icon: Icons.verified_user_outlined,
            size: 56,
            background: AppColors.blushPink,
          ),
          SizedBox(height: AppSpacing.sm),
          _IllustrationLabel(),
        ],
      ),
    );
  }
}

class _IllustrationLabel extends StatelessWidget {
  const _IllustrationLabel();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Incident reporting & case linking',
      textAlign: TextAlign.center,
      style: AppType.label.copyWith(color: AppColors.deepBurgundy),
    );
  }
}

/// "Continue as Guest" text button.
class _GuestLink extends StatelessWidget {
  const _GuestLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonSmall),
          child: Center(
            child: Text(
              'Continue as Guest',
              textAlign: TextAlign.center,
              style: AppType.bodyStrong.copyWith(color: AppColors.burgundy),
            ),
          ),
        ),
      ),
    );
  }
}
