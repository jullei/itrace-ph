import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/widgets/whole_words_text.dart';

/// Page title and subtitle with Figma's left arrow beside them, as on 5.2
/// Incident Reports, 5.10 Incident Records and 5.11 Notifications.
///
/// On 5.2 and 5.10 the arrow is "Back to Home" and returns to the Personnel
/// Dashboard, not to the previous page.
class BackToHomeTitle extends StatelessWidget {
  const BackToHomeTitle({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBackToHome,
    this.backLabel = 'Back to Home',
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBackToHome;

  /// What screen readers call the arrow.
  final String backLabel;

  /// A text action on the right of the title, for example "Mark all read".
  final String? actionLabel;

  /// Disabled, and drawn muted, when null.
  final VoidCallback? onAction;

  static const TextStyle _actionStyle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 15 / 12,
    letterSpacing: 0,
  );

  static const double _icon = 32;

  /// Figma: the title starts 40 px in, 8 px after the arrow.
  static const double _gap = 8;

  /// The action's width at the current text size.
  double _actionWidth(BuildContext context, String label) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: label, style: _actionStyle),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final String? actionLabel = this.actionLabel;
    // With very large text the action goes under the subtitle, so the
    // title keeps its room.
    final bool isActionBelow =
        actionLabel != null && MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final double actionWidth = actionLabel == null || isActionBelow
        ? 0
        : _actionWidth(context, actionLabel);

    Widget action(String label) => Semantics(
      button: true,
      enabled: onAction != null,
      label: label,
      excludeSemantics: true,
      onTap: onAction,
      child: InkWell(
        onTap: onAction,
        borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PersonnelSizes.tapTargetMinimum,
          ),
          child: Align(
            // Figma: centered on the title's line.
            alignment: isActionBelow
                ? Alignment.centerLeft
                : Alignment.topRight,
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: EdgeInsets.only(top: isActionBelow ? 0 : 4 + 4.5),
              child: Text(
                label,
                style: _actionStyle.copyWith(
                  color: onAction == null
                      ? AppColors.textMuted
                      : AppColors.burgundy,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Figma: the arrow's top is 4 px above the title's. The 44 px tap areas
    // start at the arrow and the action. The arrow's overlaps the title's
    // first few pixels, which are not tappable themselves.
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: _icon + _gap, top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  right: actionWidth == 0
                      ? 0
                      : actionWidth + PersonnelSizes.space8,
                ),
                child: Semantics(
                  header: true,
                  child: WholeWordsText(
                    title,
                    style: AppTextStyles.personnelTitle.copyWith(
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              WholeWordsText(
                subtitle,
                style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
              ),
              if (isActionBelow) action(actionLabel),
            ],
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          width: PersonnelSizes.tapTargetMinimum,
          height: PersonnelSizes.tapTargetMinimum,
          child: Semantics(
            button: true,
            label: backLabel,
            child: InkResponse(
              onTap: onBackToHome,
              radius: PersonnelSizes.tapTargetMinimum / 2,
              child: Align(
                alignment: Alignment.topLeft,
                child: Image.asset(
                  'assets/icons/arrow_left_32.png',
                  width: _icon,
                  height: _icon,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
        if (actionLabel != null && !isActionBelow)
          Positioned(right: 0, top: 0, child: action(actionLabel)),
      ],
    );
  }
}
