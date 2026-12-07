import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/widgets/personnel_content_width.dart';
import 'action_button.dart';

/// A screen's main actions, stacked in a bar above the personnel navigation.
///
/// Use [BottomActionBar.fits] to decide whether the bar can stay fixed. If it
/// cannot, show [BottomActionBar.inline] at the end of the page instead: the
/// same buttons in the same order and size.
class BottomActionBar extends StatelessWidget {
  /// Fixed at the bottom of the screen, with a line above it.
  const BottomActionBar({
    super.key,
    required this.semanticLabel,
    required this.actions,
    this.footer,
    this.wide = false,
  }) : _isInline = false;

  /// At the end of the scrolling page, for short screens.
  const BottomActionBar.inline({
    super.key,
    required this.semanticLabel,
    required this.actions,
    this.footer,
    this.wide = false,
  }) : _isInline = true;

  static const double _padding = PersonnelSizes.space12;
  static const double _gap = PersonnelSizes.space8;
  static const double _lineWidth = 1;

  /// Read by screen readers, for example "Review actions".
  final String semanticLabel;
  final List<ActionButton> actions;

  /// Small text under the buttons, for example a helper line.
  final Widget? footer;

  /// For a page that uses the wide layout: the bar is as wide as the page,
  /// and the buttons sit side by side once there is room.
  final bool wide;
  final bool _isInline;

  /// Whether the fixed bar leaves the page at least half of [height].
  ///
  /// [width] is the screen width. The bar's height is worked out from its
  /// buttons, so the choice is made before anything is drawn and the
  /// layout does not jump.
  static bool fits(
    BuildContext context, {
    required List<ActionButton> actions,
    required double width,
    required double height,
    double footerHeight = 0,
  }) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    // Room for a label: the bar's margins, the button's padding and border.
    final double buttonWidth = _min(
      width - 2 * PersonnelSizes.screenMargin,
      PersonnelSizes.maxContentWidth,
    );
    final double labelWidth =
        buttonWidth - 2 * (ActionButton.sidePadding + 1.5);

    double barHeight =
        2 * _padding + _lineWidth + _gap * (actions.length - 1) + footerHeight;
    for (final action in actions) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: action.label, style: ActionButton.textStyle),
        textScaler: scaler,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: labelWidth);
      barHeight += _max(
        ActionButton.minHeightFor(action.kind),
        painter.height + 2 * PersonnelSizes.space12,
      );
      painter.dispose();
    }
    return barHeight <= height / 2;
  }

  static double _max(double a, double b) => a > b ? a : b;

  static double _min(double a, double b) => a < b ? a : b;

  @override
  Widget build(BuildContext context) {
    final Widget stacked = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _gap,
      children: [...actions, ?footer],
    );
    final Widget buttons = !wide
        ? stacked
        : LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 720) return stacked;
              // One action: centered, as wide as the Admin's buttons.
              if (actions.length < 2) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: stacked,
                  ),
                );
              }
              // Wide pages: one row, the main action first, as when stacked.
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: _gap,
                    children: [
                      for (final ActionButton action in actions)
                        Expanded(child: action),
                    ],
                  ),
                  ?footer,
                ],
              );
            },
          );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: _isInline
          ? Padding(
              padding: const EdgeInsets.only(top: PersonnelSizes.space16),
              child: buttons,
            )
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.softGrey, width: _lineWidth),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  PersonnelSizes.screenMargin,
                  _padding + _lineWidth,
                  PersonnelSizes.screenMargin,
                  _padding,
                ),
                // Lines up with the page content in landscape.
                child: PersonnelContentWidth(wide: wide, child: buttons),
              ),
            ),
    );
  }
}
