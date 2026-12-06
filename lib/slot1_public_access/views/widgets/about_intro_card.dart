import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../models/about_content.dart';
import 'app_card.dart';
import 'itrace_logo.dart';

/// Card explaining what iTracePH is.
class AboutIntroCard extends StatelessWidget {
  const AboutIntroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const ITraceLogo(size: 52),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'What is iTracePH?',
            textAlign: TextAlign.center,
            style: AppType.titleSmall.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            aboutIntro,
            textAlign: TextAlign.center,
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
