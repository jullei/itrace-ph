import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/page_top_bar.dart';
import '../controllers/about_controller.dart';
import 'widgets/about_intro_card.dart';
import 'widgets/info_row.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/role_card.dart';

/// Figma 1.5 Explore · About iTracePH.
class AboutView extends StatefulWidget {
  const AboutView({super.key});

  @override
  State<AboutView> createState() => _AboutViewState();
}

class _AboutViewState extends State<AboutView> {
  static const SizedBox _gap = SizedBox(height: 12.66);

  late final AboutController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AboutController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PublicBottomNav(
        selectedTab: PublicNavTab.explore,
        onHome: _controller.goHome,
        onGuide: _controller.openGuide,
        onLogIn: _controller.logIn,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.screenPadding,
            8.44,
            AppConstants.screenPadding,
            16.88,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageTopBar(title: 'About iTracePH', onBack: _controller.goBack),
              _gap,
              const AboutIntroCard(),
              for (final feature in _controller.features) ...[
                _gap,
                InfoRow(
                  title: feature.title,
                  description: feature.description,
                  iconPath: feature.iconPath,
                ),
              ],
              _gap,
              Padding(
                padding: const EdgeInsets.only(top: 4.22),
                child: Text(
                  'Who uses iTracePH',
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
              ),
              _gap,
              _buildRoleCards(),
              _gap,
              Text(
                'Version 1.0.0 · Terms · Privacy Policy',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCards() {
    // IntrinsicHeight keeps the cards equally tall if a description wraps.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8.44,
        children: [
          for (final role in _controller.roles)
            Expanded(child: RoleCard(role: role)),
        ],
      ),
    );
  }
}
