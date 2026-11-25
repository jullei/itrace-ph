import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Says what does not work yet. Not part of the Figma design.
class DemoNote extends StatelessWidget {
  const DemoNote({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border.all(color: AppColors.warningText),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.meta.copyWith(
          color: AppColors.warningText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
