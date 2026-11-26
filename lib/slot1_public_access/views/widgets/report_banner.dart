import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'pill_button.dart';

/// Burgundy banner with the Report now button.
class ReportBanner extends StatelessWidget {
  const ReportBanner({super.key, required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.88, vertical: 14.77),
      decoration: BoxDecoration(
        color: AppColors.burgundy,
        borderRadius: BorderRadius.circular(16.88),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Report now moves below the icon if very large text needs room.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8.44,
            children: [
              Container(
                width: 37.98,
                height: 37.98,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.paleBlush,
                  borderRadius: BorderRadius.circular(10.55),
                ),
                child: Image.asset(
                  'assets/icons/upload.png',
                  width: 24,
                  height: 24,
                  excludeFromSemantics: true,
                ),
              ),
              PillButton(
                label: 'Report now',
                style: AppTextStyles.buttonSmall,
                radius: 12.66,
                onTap: onReport,
              ),
            ],
          ),
          const SizedBox(height: 6.33),
          Text(
            'Been scammed or saw a crime?\nReport it safely.',
            style: AppTextStyles.bannerTitle.copyWith(
              color: AppColors.pureWhite,
            ),
          ),
          const SizedBox(height: 6.33),
          Text(
            'You can choose to stay anonymous.',
            style: AppTextStyles.small.copyWith(color: AppColors.paleBlush),
          ),
        ],
      ),
    );
  }
}
