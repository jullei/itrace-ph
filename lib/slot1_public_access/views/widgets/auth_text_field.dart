import 'package:flutter/foundation.dart' show kIsWeb;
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

/// The "Show" or "Hide" link at the end of a password box, or an eye icon
/// with [asIcon]. The cursor stays in the box, so Backspace and Delete keep
/// working whether the password is shown or hidden.
class ShowPasswordToggle extends StatefulWidget {
  const ShowPasswordToggle({
    super.key,
    required this.isVisible,
    required this.onToggle,
    required this.controller,
    required this.inputFocusNode,
    this.asIcon = false,
  });

  final bool isVisible;
  final VoidCallback onToggle;
  final TextEditingController controller;
  final FocusNode inputFocusNode;

  /// An eye icon instead of the words Show and Hide.
  final bool asIcon;

  @override
  State<ShowPasswordToggle> createState() => _ShowPasswordToggleState();
}

class _ShowPasswordToggleState extends State<ShowPasswordToggle> {
  /// Whether the box had the cursor when the pointer went down. A click can
  /// take the cursor out of the box before the tap is complete.
  bool _hadFocus = false;

  void _toggle() {
    final FocusNode node = widget.inputFocusNode;
    final TextEditingController controller = widget.controller;
    final bool wasFocused = _hadFocus || node.hasFocus;
    _hadFocus = false;
    final TextSelection selection = controller.selection;
    widget.onToggle();
    if (!wasFocused) return;

    // In a browser on a computer, the browser's own text box behind the
    // field can lose the typed text when it switches between hidden and
    // shown, and Backspace and Delete then do nothing. Leaving the box for
    // one frame and coming back gives it a fresh text box with the text.
    final bool refresh = kIsWeb && _isDesktop(Theme.of(context).platform);
    if (refresh) node.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || node.context == null) return;
      node.requestFocus();
      // Once the box has the cursor again, put it back where it was.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !selection.isValid) return;
        if (selection.end > controller.text.length) return;
        controller.selection = selection;
      });
    });
  }

  static bool _isDesktop(TargetPlatform platform) => switch (platform) {
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.linux => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final String label = widget.isVisible ? 'Hide password' : 'Show password';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _hadFocus = widget.inputFocusNode.hasFocus,
        child: InkWell(
          borderRadius: widget.asIcon
              ? null
              : BorderRadius.circular(AppRadii.sm),
          customBorder: widget.asIcon ? const CircleBorder() : null,
          canRequestFocus: false,
          onTap: _toggle,
          child: widget.asIcon
              ? Tooltip(
                  message: label,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      widget.isVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    widget.isVisible ? 'Hide' : 'Show',
                    style: AppType.bodyStrong.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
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
