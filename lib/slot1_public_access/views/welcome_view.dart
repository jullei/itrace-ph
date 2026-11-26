import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/app_button.dart';
import '../controllers/welcome_controller.dart';
import 'widgets/itrace_logo.dart';

/// Figma 1.1 Welcome.
class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key});

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView> {
  static const SizedBox _gap = SizedBox(height: 12.66);

  late final WelcomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WelcomeController(Navigator.of(context));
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
                    const _Brand(),
                    _gap,
                    const _IllustrationCard(),
                    _gap,
                    Text(
                      'Report scams safely.\nTrace incidents together.',
                      style: AppTextStyles.heading.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    _gap,
                    Text(
                      'File a report, upload evidence, and track status '
                      'updates. Authorized personnel review and link related '
                      'cases.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    _gap,
                    // Pushes the buttons to the bottom.
                    const Spacer(),
                    _gap,
                    AppButton(label: 'Log in', onPressed: _controller.logIn),
                    _gap,
                    AppButton.outlined(
                      label: 'Create an account',
                      onPressed: _controller.createAccount,
                    ),
                    _gap,
                    _GuestLink(onTap: _controller.exploreAsGuest),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small logo and app name at the top.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.55),
      child: Row(
        children: [
          const ITraceLogo(size: 37.98, fontSize: 9.495),
          const SizedBox(width: 8.44),
          // Shrinks only if very large text would not fit. Never breaks.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppConstants.brandName,
                style: AppTextStyles.title.copyWith(color: AppColors.textDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The illustration area. Figma itself labels this as a placeholder.
class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard();

  @override
  Widget build(BuildContext context) {
    // Grows if very large text needs more room.
    return Container(
      constraints: const BoxConstraints(minHeight: 221.55),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(21.1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46.42,
            height: 46.42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.blushPink,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/icons/shield_check.png',
              width: 24,
              height: 25,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 8.44),
          Text(
            'Encrypted incident reporting & case linking',
            textAlign: TextAlign.center,
            style: AppTextStyles.label.copyWith(color: AppColors.deepBurgundy),
          ),
        ],
      ),
    );
  }
}

/// "Explore as guest" text link. The whole row is tappable.
class _GuestLink extends StatelessWidget {
  const _GuestLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.22),
          child: Text(
            'Explore as guest',
            textAlign: TextAlign.center,
            style: AppTextStyles.link.copyWith(color: AppColors.burgundy),
          ),
        ),
      ),
    );
  }
}
