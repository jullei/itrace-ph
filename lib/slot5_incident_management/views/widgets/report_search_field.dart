import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Search box on the Incident Reports and Incident Records screens.
class ReportSearchField extends StatelessWidget {
  const ReportSearchField({
    super.key,
    required this.onChanged,
    this.hint = 'Search ID, title, user or category',
  });

  final ValueChanged<String> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      // Report IDs and names must not be changed by the keyboard.
      autocorrect: false,
      enableSuggestions: false,
      style: AppTextStyles.searchInput.copyWith(color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 1,
        hintStyle: AppTextStyles.searchInput.copyWith(
          color: AppColors.textMuted,
        ),
        filled: true,
        fillColor: AppColors.pureWhite,
        isDense: true,
        // Same height on every platform.
        visualDensity: VisualDensity.standard,
        // Makes the box 44 tall, the smallest allowed tap area.
        contentPadding: const EdgeInsets.fromLTRB(0, 13.5, 12.5, 13.5),
        prefixIcon: Padding(
          // Figma's gap is 8. Flutter adds the other 4.
          padding: const EdgeInsets.only(left: 12.5, right: 4),
          child: Image.asset(
            'assets/icons/search.png',
            width: 16,
            height: 16,
            excludeFromSemantics: true,
          ),
        ),
        prefixIconConstraints: const BoxConstraints(),
        enabledBorder: _border(AppColors.softGrey),
        focusedBorder: _border(AppColors.burgundy),
      ),
    );
  }

  OutlineInputBorder _border(Color color) {
    return OutlineInputBorder(
      gapPadding: 0,
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: 1.5),
    );
  }
}
