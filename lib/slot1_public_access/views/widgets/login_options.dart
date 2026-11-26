import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Remember me checkbox and the Forgot password label.
class LoginOptions extends StatelessWidget {
  const LoginOptions({
    super.key,
    required this.isRemembered,
    required this.onToggleRemembered,
  });

  final bool isRemembered;
  final VoidCallback onToggleRemembered;

  @override
  Widget build(BuildContext context) {
    // Wrap uses two lines if both parts do not fit on one.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8.44,
      runSpacing: 8.44,
      children: [
        Semantics(
          checked: isRemembered,
          child: InkWell(
            onTap: onToggleRemembered,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CheckBox(isChecked: isRemembered),
                const SizedBox(width: 8.44),
                // Wraps by word if very large text needs room.
                Flexible(
                  child: Text(
                    'Remember me',
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // PLACEHOLDER: Figma has no destination for this yet.
        Text(
          'Forgot password?',
          style: AppTextStyles.label.copyWith(color: AppColors.burgundy),
        ),
      ],
    );
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.isChecked});

  final bool isChecked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18.99,
      height: 18.99,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isChecked ? AppColors.burgundy : AppColors.pureWhite,
        border: Border.all(
          color: isChecked ? AppColors.burgundy : AppColors.warmGrey,
          width: 1.582,
        ),
        borderRadius: BorderRadius.circular(5.275),
      ),
      child: isChecked
          ? const Icon(Icons.check, size: 14, color: AppColors.pureWhite)
          : null,
    );
  }
}
