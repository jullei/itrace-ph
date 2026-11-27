import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';

/// The two reports side by side, as in Figma 6.2: "This report" in
/// Burgundy, "Suggested match" in white.
class ReportPairTiles extends StatelessWidget {
  const ReportPairTiles({
    super.key,
    required this.thisReference,
    required this.matchReference,
  });

  final String thisReference;
  final String matchReference;

  static const double _gap = PersonnelSizes.space8;

  /// Whether every word of both labels fits in a tile half as wide as
  /// [width]. References shrink to fit, so they are not checked.
  bool _fitsSideBySide(BuildContext context, double width) {
    final double room = (width - _gap) / 2 - 2 * PersonnelSizes.cardPadding;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    for (final word in ['This', 'report', 'Suggested', 'match']) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: word, style: PersonnelTextStyles.meta),
        textScaler: scaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final double wordWidth = painter.width;
      painter.dispose();
      if (wordWidth > room) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final Widget mine = _Tile(
      label: 'This report',
      reference: thisReference,
      isThisReport: true,
    );
    final Widget theirs = _Tile(
      label: 'Suggested match',
      reference: matchReference,
      isThisReport: false,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // With very large text, one tile above the other.
        if (!_fitsSideBySide(context, constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [mine, theirs],
          );
        }

        // Both tiles are as tall as the taller one.
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: mine),
              const SizedBox(width: _gap),
              Expanded(child: theirs),
            ],
          ),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.reference,
    required this.isThisReport,
  });

  final String label;
  final String reference;
  final bool isThisReport;

  @override
  Widget build(BuildContext context) {
    final Color text = isThisReport ? AppColors.pureWhite : AppColors.textDark;

    return Semantics(
      container: true,
      label: '$label: $reference',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isThisReport ? AppColors.burgundy : AppColors.pureWhite,
          borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
          border: isThisReport ? null : Border.all(color: AppColors.softGrey),
        ),
        child: Padding(
          padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: PersonnelTextStyles.meta.copyWith(
                  color: isThisReport
                      ? AppColors.pureWhite
                      : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: PersonnelSizes.space2),
              // A reference cannot wrap at its hyphens, so with very large
              // text it shrinks to fit instead of breaking inside a number.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  reference,
                  style: PersonnelTextStyles.cardTitle.copyWith(color: text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
