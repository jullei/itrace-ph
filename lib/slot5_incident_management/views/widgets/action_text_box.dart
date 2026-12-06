import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Several-line text box with its label above, for the action forms.
class ActionTextBox extends StatelessWidget {
  const ActionTextBox({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.hint,
    this.enabled = true,
    this.errorText,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final String? hint;
  final bool enabled;

  /// Shown under the box, for example "Write what you need."
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: AppTextStyles.smallStrong.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            enabled: enabled,
            minLines: 4,
            maxLines: 8,
            maxLength: maxLength,
            onChanged: onChanged,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            style: AppTextStyles.input.copyWith(color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTextStyles.input.copyWith(
                color: AppColors.textMuted,
              ),
              errorText: errorText,
              filled: true,
              fillColor: AppColors.pureWhite,
              enabledBorder: _border(AppColors.softGrey),
              disabledBorder: _border(AppColors.softGrey),
              focusedBorder: _border(AppColors.burgundy),
              errorBorder: _border(AppColors.burgundy),
              focusedErrorBorder: _border(AppColors.burgundy),
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12.66),
    borderSide: BorderSide(color: color, width: 1.266),
  );
}
