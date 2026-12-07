import 'dart:math';

import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../services/slot6_live.dart';

/// Figma 6.5's dark banner after a suggestion is dismissed, with Undo.
///
/// Figma says the reason was saved to the audit trail. Nothing is saved, so
/// the banner says so instead.
class UndoBanner extends StatelessWidget {
  const UndoBanner({super.key, required this.onUndo});

  final VoidCallback onUndo;

  static const String title = 'Suggestion dismissed';
  static String get message =>
      slot6IsLive ? 'Reason saved.' : 'Demo only. The reason was not saved.';

  static final TextStyle _titleStyle = PersonnelTextStyles.cardTitle.copyWith(
    color: AppColors.pureWhite,
    fontSize: 14,
  );
  static final TextStyle _messageStyle = PersonnelTextStyles.meta.copyWith(
    color: AppColors.softGrey,
  );
  static final TextStyle _undoStyle = PersonnelTextStyles.action.copyWith(
    color: AppColors.pureWhite,
    fontWeight: FontWeight.w700,
  );

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    PersonnelSizes.space16,
    PersonnelSizes.space8,
    PersonnelSizes.space4,
    PersonnelSizes.space8,
  );
  static const double _undoPadding = PersonnelSizes.space12;

  static double _measure(
    TextScaler scaler,
    String text,
    TextStyle style, [
    double maxWidth = double.infinity,
  ]) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: scaler,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: max(0, maxWidth));
    final double size = maxWidth.isInfinite ? painter.width : painter.height;
    painter.dispose();
    return size;
  }

  static double _undoWidth(TextScaler scaler) => max(
    PersonnelSizes.tapTarget,
    _measure(scaler, 'Undo', _undoStyle) + 2 * _undoPadding,
  );

  /// Whether every word fits beside Undo in a banner [width] wide. If not,
  /// Undo goes under the text, so no word breaks.
  static bool _fitsBesideUndo(TextScaler scaler, double width) {
    final double room = width - _padding.horizontal - _undoWidth(scaler);
    for (final (text, style) in [
      (title, _titleStyle),
      (message, _messageStyle),
    ]) {
      for (final word in text.split(' ')) {
        if (_measure(scaler, word, style) > room) return false;
      }
    }
    return true;
  }

  /// About how tall the banner is when it is [width] wide, so a screen can
  /// decide where it fits before drawing it.
  static double estimateHeight(BuildContext context, double width) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final bool beside = _fitsBesideUndo(scaler, width);
    final double textWidth =
        width - _padding.horizontal - (beside ? _undoWidth(scaler) : 0);
    final double textHeight =
        _measure(scaler, title, _titleStyle, textWidth) +
        PersonnelSizes.space2 +
        _measure(scaler, message, _messageStyle, textWidth);
    return _padding.vertical +
        (beside
            ? max(PersonnelSizes.tapTarget, textHeight)
            : textHeight + PersonnelSizes.tapTarget);
  }

  @override
  Widget build(BuildContext context) {
    // Announced by screen readers when it appears.
    final Widget text = Semantics(
      container: true,
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _titleStyle),
          const SizedBox(height: PersonnelSizes.space2),
          Text(message, style: _messageStyle),
        ],
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      // Material, so Undo's ripple shows on the dark background.
      child: Material(
        color: AppColors.textDark,
        borderRadius: BorderRadius.circular(PersonnelSizes.cardRadius),
        child: Padding(
          padding: _padding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool beside = _fitsBesideUndo(
                MediaQuery.textScalerOf(context),
                constraints.maxWidth + _padding.horizontal,
              );
              if (!beside) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        right: PersonnelSizes.space12,
                      ),
                      child: text,
                    ),
                    _undoButton(),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: text),
                  _undoButton(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _undoButton() {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onUndo,
        borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: PersonnelSizes.tapTarget,
            minHeight: PersonnelSizes.tapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _undoPadding),
            child: Center(
              widthFactor: 1,
              child: Text('Undo', style: _undoStyle),
            ),
          ),
        ),
      ),
    );
  }
}
