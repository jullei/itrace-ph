import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_constants.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import 'itrace_logo.dart';
import 'pill_button.dart';

/// Logo, app name and the Log in button at the top of Guest Home.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key, required this.onLogIn});

  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const ITraceLogo(size: 36),
        const SizedBox(width: AppSpacing.xs + 2),
        // Shrinks only if large text would not fit. Never breaks.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppConstants.brandName,
              style: AppType.titleSmall.copyWith(color: AppColors.textDark),
            ),
          ),
        ),
        PillButton(label: 'Log in', outlined: true, onTap: onLogIn),
      ],
    );
  }
}
