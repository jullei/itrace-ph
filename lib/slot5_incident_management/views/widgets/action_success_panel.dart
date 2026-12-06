import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'action_button.dart';

/// What an action form shows instead of the form after the server confirmed.
/// Build it only when the action really succeeded.
class ActionSuccessPanel extends StatelessWidget {
  const ActionSuccessPanel({
    super.key,
    required this.title,
    required this.message,
    required this.onDone,
  });

  final String title;
  final String message;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.cream,
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/icons/check_success.png',
              width: 26,
              height: 26,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.detailTitle.copyWith(
              color: AppColors.textDark,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        ActionButton(
          label: 'Back to report',
          kind: ActionKind.primary,
          onTap: onDone,
        ),
      ],
    );
  }
}
