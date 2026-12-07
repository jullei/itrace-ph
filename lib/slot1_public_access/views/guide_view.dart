import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/guide_controller.dart';
import '../models/guide_step.dart';
import 'widgets/auth_page.dart';
import 'widgets/form_parts.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/segmented_tabs.dart';

/// Figma 1.7 Guide: Get started and File a report, as two tabs. The steps
/// slide between tabs and the buttons stay at the bottom of the screen.
class GuideView extends StatefulWidget {
  const GuideView({super.key});

  @override
  State<GuideView> createState() => _GuideViewState();
}

class _GuideViewState extends State<GuideView> {
  late final GuideController _controller;
  int _slideDirection = 1;

  @override
  void initState() {
    super.initState();
    _controller = GuideController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectTab(GuideTab tab) {
    _slideDirection = tab.index > _controller.tab.index ? 1 : -1;
    _controller.selectTab(tab);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final GuideTab tab = _controller.tab;
        return AuthPage(
          gap: AppSpacing.md,
          bottomNavigationBar: PublicBottomNav(
            selectedTab: PublicNavTab.guide,
            onHome: _controller.goHome,
            onExplore: _controller.openExplore,
            onLogIn: _controller.logIn,
          ),
          sideNavigation: PublicRail(
            selectedTab: PublicNavTab.guide,
            onHome: _controller.goHome,
            onExplore: _controller.openExplore,
            onLogIn: _controller.logIn,
          ),
          footer: [
            TabPageSwitcher(
              direction: _slideDirection,
              child: Column(
                key: ValueKey<GuideTab>(tab),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: switch (tab) {
                  // Figma 1.7.1.
                  GuideTab.getStarted => [
                    FormButton(
                      label: 'Create an account',
                      onPressed: _controller.createAccount,
                    ),
                    FormButton.outlined(
                      label: 'Log in',
                      onPressed: _controller.logIn,
                    ),
                  ],
                  // Figma 1.7.2: the report form comes after logging in.
                  GuideTab.fileReport => [
                    FormButton(
                      label: 'Start a report',
                      onPressed: _controller.startReport,
                    ),
                  ],
                },
              ),
            ),
          ],
          children: [
            const AuthHeading('Guide'),
            SegmentedTabs<GuideTab>(
              values: GuideTab.values,
              labelOf: (tab) => tab.label,
              selected: tab,
              onSelected: _selectTab,
            ),
            TabPageSwitcher(
              direction: _slideDirection,
              child: Column(
                key: ValueKey<GuideTab>(tab),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  AuthSubtitle(
                    tab == GuideTab.getStarted
                        ? 'New to iTracePH? Follow these steps before you '
                              'register or log in.'
                        : 'Prepare before you report. This guide does not '
                              'file a report with any agency.',
                  ),
                  for (final (index, step) in _controller.steps.indexed)
                    GuideStepCard(
                      number: index + 1,
                      title: step.title,
                      description: step.description,
                    ),
                  if (tab == GuideTab.getStarted) const _PrivacyNotice(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Blue box with the Data Privacy notice (Figma "Banner · info").
class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    final TextStyle text = AppType.small.copyWith(
      color: AppColors.statusInfoText,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.statusInfoBackground,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: AppColors.statusInfoText,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  dataPrivacyTitle,
                  style: text.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Text(dataPrivacyText, style: text),
        ],
      ),
    );
  }
}
