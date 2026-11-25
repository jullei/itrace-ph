import 'package:flutter/material.dart';

/// Main button. Shows a spinner and blocks taps while [isLoading] is true.
///
/// Use AppButton for the filled style and AppButton.outlined for the outline.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
  }) : _isOutlined = false;

  const AppButton.outlined({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  }) : _isOutlined = true,
       backgroundColor = null;

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  /// Fill color. Uses the theme's color when null.
  final Color? backgroundColor;
  final bool _isOutlined;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? action = isLoading ? null : onPressed;
    final Widget content = isLoading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label);

    return _isOutlined
        ? OutlinedButton(onPressed: action, child: content)
        : FilledButton(
            onPressed: action,
            style: backgroundColor == null
                ? null
                : FilledButton.styleFrom(backgroundColor: backgroundColor),
            child: content,
          );
  }
}
