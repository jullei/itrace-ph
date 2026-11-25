import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Reminds guests that reporting needs an account.
class LoginReminder extends StatelessWidget {
  const LoginReminder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.66, vertical: 10.55),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14.77),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/icons/warning.png',
            width: 18.99,
            height: 18.99,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: 10.55),
          Expanded(
            child: Text(
              'Log in to report an incident and track its status.',
              style: AppTextStyles.smallStrong.copyWith(
                color: AppColors.warningText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
