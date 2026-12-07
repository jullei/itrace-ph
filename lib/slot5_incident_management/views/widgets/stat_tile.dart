import 'package:flutter/material.dart';

import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/dashboard_summary.dart';

/// Six status tiles, two per row (Figma 5.1): the number above the label.
///
/// If a label would break a word, it shows one tile per row.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.counts});

  static const double _gap = PersonnelSizes.space8;

  final List<StatusCount> counts;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Three per row on a wider page (tablets, browsers), two on
        // phones, one when even two would not fit the text.
        bool fits(int perRow) {
          final double width =
              (constraints.maxWidth - _gap * (perRow - 1)) / perRow;
          return counts.every(
            (count) => StatTile.fitsStacked(count, width, scaler),
          );
        }

        final int perRow = constraints.maxWidth >= 720 && fits(3)
            ? 3
            : fits(2)
            ? 2
            : 1;

        return Column(
          spacing: _gap,
          children: [
            for (int i = 0; i < counts.length; i += perRow)
              // IntrinsicHeight keeps both tiles equally tall.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (final count in counts.skip(i).take(perRow))
                      Expanded(child: StatTile(statusCount: count)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Colored tile showing how many reports have one status. Not tappable.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.statusCount});

  static const double _padding = PersonnelSizes.space12;

  /// Hi-fi: 22 px bold count, 12 px regular label, tile 62 tall.
  static const TextStyle _numberStyle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 26 / 22,
    letterSpacing: 0,
  );
  static const TextStyle _labelStyle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 15 / 12,
    letterSpacing: 0,
  );
  static const double _minHeight = 62;

  final StatusCount statusCount;

  /// Whether each word of the label fits on a line below the number.
  static bool fitsStacked(
    StatusCount count,
    double tileWidth,
    TextScaler scaler,
  ) {
    final double room = tileWidth - 2 * _padding;
    return count.label
        .split(' ')
        .every((word) => _width(word, _labelStyle, scaler) <= room);
  }

  static double _width(String text, TextStyle style, TextScaler scaler) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textScaler: scaler,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final Color color = statusCount.status.textColor;
    final Widget number = Text(
      '${statusCount.count}',
      style: _numberStyle.copyWith(color: color),
    );
    final Widget label = Text(
      statusCount.label,
      style: _labelStyle.copyWith(color: color, fontWeight: FontWeight.w400),
    );

    // Read as one item, for example "2 Submitted".
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: _padding,
          vertical: PersonnelSizes.space8,
        ),
        decoration: BoxDecoration(
          color: statusCount.status.backgroundColor,
          borderRadius: BorderRadius.circular(16.88),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [number, label],
        ),
      ),
    );
  }
}
