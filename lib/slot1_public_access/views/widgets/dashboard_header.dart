import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_constants.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'itrace_logo.dart';
import 'pill_button.dart';

/// Logo, app name and Log in button.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key, required this.onLogIn});

  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.22),
      child: Row(
        children: [
          const ITraceLogo(size: 33.76, fontSize: 9.495),
          const SizedBox(width: 8.44),
          // Shrinks only if large text would not fit. Never breaks.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppConstants.brandName,
                style: AppTextStyles.brand.copyWith(color: AppColors.textDark),
              ),
            ),
          ),
          PillButton(
            label: 'Log in',
            style: AppTextStyles.label,
            radius: 14.77,
            borderWidth: 1.266,
            onTap: onLogIn,
          ),
        ],
      ),
    );
  }
}
