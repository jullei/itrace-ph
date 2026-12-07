import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';

/// How important an action is, which decides its look.
enum ActionKind {
  /// The main action. Filled Burgundy.
  primary,

  /// Other actions. White with a Burgundy outline.
  secondary,

  /// Actions that turn something down, for example rejecting a report.
  destructive,

  /// Minor actions, for example viewing history. Text only.
  quiet,

  /// Leaving, for example Log out (Figma 5.12). White with a Deep Burgundy
  /// outline and label.
  exit,

  /// Confirms a question sheet, for example Log out. Filled dark, as on the
  /// public screens' confirm sheets.
  dark,
}

/// Full-width action button for the personnel screens and sheets.
///
/// It is at least 51 tall, as in Figma and the public screens, and grows if
/// its label wraps. Quiet buttons are at least 48 tall.
class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.kind = ActionKind.secondary,
    this.minHeight,
    this.isOnWhite = false,
    this.disabledTextColor,
  });

  static const TextStyle textStyle = AppTextStyles.personnelButton;

  /// Space on the left and right of the label.
  static const double sidePadding = PersonnelSizes.space16;
  static const double _borderWidth = 1.5;

  /// Smallest height of a button of [kind].
  static double minHeightFor(ActionKind kind) =>
      kind == ActionKind.quiet ? PersonnelSizes.tapTarget : 51;

  final String label;

  /// Disabled when null. Disabled buttons are grey, whatever their [kind].
  final VoidCallback? onTap;
  final ActionKind kind;

  /// Replaces the kind's smallest height, for example 52 for the main
  /// button on Report Details (hi-fi).
  final double? minHeight;

  /// Draws a destructive button on white instead of pale pink (hi-fi 5.3b).
  final bool isOnWhite;

  /// Label colour while disabled, for example #A59D9B on Verify (hi-fi 5.5).
  final Color? disabledTextColor;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color text, Color? border) = switch (kind) {
      // Text Muted on Soft Grey is still readable (contrast 4.8).
      _ when onTap == null => (
        AppColors.softGrey,
        disabledTextColor ?? AppColors.textMuted,
        null,
      ),
      ActionKind.primary => (AppColors.burgundy, AppColors.pureWhite, null),
      ActionKind.secondary => (
        AppColors.pureWhite,
        AppColors.burgundy,
        AppColors.burgundy,
      ),
      ActionKind.destructive => (
        AppColors.paleBlush,
        AppColors.deepBurgundy,
        AppColors.deepBurgundy,
      ),
      ActionKind.quiet => (Colors.transparent, AppColors.burgundy, null),
      ActionKind.dark => (AppColors.textDark, AppColors.pureWhite, null),
      ActionKind.exit => (
        AppColors.pureWhite,
        AppColors.deepBurgundy,
        AppColors.deepBurgundy,
      ),
    };

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: isOnWhite && onTap != null ? AppColors.pureWhite : fill,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border, width: _borderWidth),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: minHeight ?? minHeightFor(kind),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: sidePadding,
                vertical: PersonnelSizes.space12,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: textStyle.copyWith(color: text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two actions side by side. They stack if either label would wrap.
class ActionPair extends StatelessWidget {
  const ActionPair({super.key, required this.first, required this.second});

  static const double _gap = PersonnelSizes.space8;

  final ActionButton first;
  final ActionButton second;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double room =
            (constraints.maxWidth - _gap) / 2 -
            2 * (ActionButton.sidePadding + ActionButton._borderWidth);
        final bool fits = [
          first.label,
          second.label,
        ].every((label) => _width(label, scaler) <= room);

        if (!fits) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [first, second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _gap,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  static double _width(String text, TextScaler scaler) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: ActionButton.textStyle),
      textScaler: scaler,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }
}
