import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import 'auth_page.dart';

/// A labelled input for the Slot 1 forms.
///
/// The controller decides the messages: [error] replaces [helper] and turns
/// the border red; [highlighted] turns the border red without a message.
/// Messages slide in and out instead of jumping.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.hint,
    this.helper,
    this.error,
    this.highlighted = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.focusNode,
    this.obscureText = false,
    this.enableSuggestions = true,
    this.inputFormatters,
    this.trailing,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
  });

  /// The label without the required star.
  final String label;
  final TextEditingController controller;

  /// Adds a red star after the label.
  final bool isRequired;
  final String? hint;

  /// Grey text below the box, shown when there is no error.
  final String? helper;
  final String? error;
  final bool highlighted;
  final TextInputType? keyboardType;

  /// Next moves to the following field; Done runs [onSubmitted].
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;

  /// Lets the phone's password manager or contacts fill the box.
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final bool obscureText;

  /// Set to false for emails and passwords, so the keyboard does not correct
  /// or learn them.
  final bool enableSuggestions;
  final List<TextInputFormatter>? inputFormatters;

  /// A Show link or an icon button at the end of the box.
  final Widget? trailing;

  /// For pickers: the box opens a list instead of a keyboard.
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final bool isRed = highlighted || error != null;
    final String? note = error ?? helper;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Screen readers get the label from the input instead.
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: label,
              children: [
                if (isRequired)
                  const TextSpan(
                    text: '*',
                    style: TextStyle(color: AppColors.burgundy),
                  ),
              ],
            ),
            style: AppType.label.copyWith(color: AppColors.textMuted),
          ),
        ),
        const SizedBox(height: AppSpacing.xs - 2),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            autofillHints: readOnly ? null : autofillHints,
            obscureText: obscureText,
            autocorrect: enableSuggestions,
            enableSuggestions: enableSuggestions,
            inputFormatters: inputFormatters,
            readOnly: readOnly,
            showCursor: !readOnly,
            enableInteractiveSelection: !readOnly,
            onTap: onTap,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            cursorColor: AppColors.burgundy,
            style: AppType.input.copyWith(color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppType.input.copyWith(
                color: AppColors.stoneGrey,
                fontWeight: FontWeight.w400,
              ),
              filled: true,
              fillColor: AppColors.pureWhite,
              isDense: true,
              // 14 + 20 + 14 = the 48 px field height.
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              enabledBorder: _border(
                isRed ? AppColors.burgundy : AppColors.softGrey,
                isRed ? AppStroke.thick : AppStroke.thin,
              ),
              focusedBorder: _border(AppColors.burgundy, AppStroke.thick),
              suffixIcon: trailing == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xxs),
                      child: trailing,
                    ),
              suffixIconConstraints: const BoxConstraints(
                minWidth: AppSizes.field,
                minHeight: 40,
              ),
            ),
          ),
        ),
        AnimatedReveal(
          child: note == null
              ? null
              : Padding(
                  key: ValueKey<String>(note),
                  padding: const EdgeInsets.only(top: AppSpacing.xs - 2),
                  child: Text(
                    note,
                    style: AppType.caption.copyWith(
                      color: error != null
                          ? AppColors.deepBurgundy
                          : AppColors.textMuted,
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  static OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      // Without this, Flutter moves the text 4 px to the right.
      gapPadding: 0,
      borderRadius: BorderRadius.circular(AppRadii.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// The "Show" or "Hide" link at the end of a password box.
class ShowPasswordToggle extends StatelessWidget {
  const ShowPasswordToggle({
    super.key,
    required this.isVisible,
    required this.onToggle,
    required this.controller,
    required this.inputFocusNode,
  });

  final bool isVisible;
  final VoidCallback onToggle;
  final TextEditingController controller;
  final FocusNode inputFocusNode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isVisible ? 'Hide password' : 'Show password',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        canRequestFocus: false,
        onTap: () {
          final bool wasFocused = inputFocusNode.hasFocus;
          final TextSelection selection = controller.selection;
          onToggle();
          if (!wasFocused) return;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (inputFocusNode.context == null) return;
            inputFocusNode.unfocus();
            inputFocusNode.requestFocus();
            if (selection.isValid) controller.selection = selection;
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            isVisible ? 'Hide' : 'Show',
            style: AppType.bodyStrong.copyWith(color: AppColors.burgundy),
          ),
        ),
      ),
    );
  }
}

/// An icon at the end of a box, such as the calendar or the chevron. With
/// [onTap] it is a button named [label] for screen readers.
class FieldIcon extends StatelessWidget {
  const FieldIcon(this.icon, {super.key, this.onTap, this.label});

  final IconData icon;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return Icon(icon, size: 20, color: AppColors.textMuted);
    }
    return IconButton(
      onPressed: onTap,
      tooltip: label,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 20, color: AppColors.textMuted),
    );
  }
}
