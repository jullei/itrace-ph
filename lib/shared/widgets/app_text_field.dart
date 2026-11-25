import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Form input with its label above the box.
///
/// Pass a function from Validators as [validator].
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enableSuggestions = true,
    this.trailing,
  });

  final String label;

  /// Example text shown while the field is empty.
  final String? hint;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  /// Set to true to hide the text, for example in password fields.
  final bool obscureText;

  /// Set to false for emails and passwords, so the keyboard does not correct
  /// or learn them.
  final bool enableSuggestions;

  /// Optional widget at the end of the box, such as a Show link.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Screen readers get the label from the input instead.
        ExcludeSemantics(
          child: Text(
            label,
            style: AppTextStyles.smallStrong.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 4.22),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            obscureText: obscureText,
            autocorrect: enableSuggestions,
            enableSuggestions: enableSuggestions,
            style: AppTextStyles.input.copyWith(color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTextStyles.input.copyWith(
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.pureWhite,
              isDense: true,
              // Same height on every platform.
              visualDensity: VisualDensity.standard,
              // Makes the box 46.42 tall, as in Figma.
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13.92,
                vertical: 14.21,
              ),
              enabledBorder: _border(AppColors.softGrey),
              focusedBorder: _border(AppColors.burgundy),
              errorBorder: _border(AppColors.burgundy),
              focusedErrorBorder: _border(AppColors.burgundy),
              suffixIcon: trailing,
              suffixIconConstraints: const BoxConstraints(),
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color) {
    return OutlineInputBorder(
      // Without this, Flutter moves the text 4 px to the right.
      gapPadding: 0,
      borderRadius: BorderRadius.circular(12.66),
      borderSide: BorderSide(color: color, width: 1.266),
    );
  }
}
