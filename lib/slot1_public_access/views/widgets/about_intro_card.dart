import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'itrace_logo.dart';

/// Card explaining what iTracePH is.
class AboutIntroCard extends StatelessWidget {
  const AboutIntroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.88),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        border: Border.all(color: AppColors.softGrey, width: 1.055),
        borderRadius: BorderRadius.circular(16.88),
      ),
      child: Column(
        children: [
          const ITraceLogo(size: 54.86, fontSize: 14.77),
          const SizedBox(height: 8.44),
          Text(
            'What is iTracePH?',
            textAlign: TextAlign.center,
            style: AppTextStyles.pageTitle.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 8.44),
          Text(
            'A safe place to report online scams and cybercrime, track report '
            'status, and help authorities link related cases.',
            textAlign: TextAlign.center,
            style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
