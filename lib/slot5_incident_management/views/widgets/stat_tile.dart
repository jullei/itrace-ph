import 'package:flutter/material.dart';

import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/dashboard_summary.dart';

/// Six status tiles, two per row.
///
/// Uses short tiles (number beside label) when every label fits on one line.
/// Otherwise uses Figma's taller tiles (number above label). If even those
/// would break a word, it shows one tile per row.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.counts});

  static const double _gap = PersonnelSizes.space8;

  final List<StatusCount> counts;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double twoPerRow = (constraints.maxWidth - _gap) / 2;
        final bool isCompact = counts.every(
          (count) => StatTile.fitsCompact(count, twoPerRow, scaler),
        );
        final bool fitsTwo =
            isCompact ||
            counts.every(
              (count) => StatTile.fitsStacked(count, twoPerRow, scaler),
            );
        final int perRow = fitsTwo ? 2 : 1;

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
                      Expanded(
                        child: StatTile(
                          statusCount: count,
                          isCompact: isCompact,
                        ),
                      ),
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
  const StatTile({super.key, required this.statusCount, this.isCompact = true});

  static const double _padding = PersonnelSizes.space12;
  static const double _compactPadding = 10;
  static const double _numberGap = PersonnelSizes.space8;

  static const TextStyle _numberStyle = AppTextStyles.title;
  static const TextStyle _labelStyle = AppTextStyles.label;

  final StatusCount statusCount;

  /// Number beside the label instead of above it.
  final bool isCompact;

  /// Whether the label fits on one line beside the number.
  static bool fitsCompact(
    StatusCount count,
    double tileWidth,
    TextScaler scaler,
  ) {
    final double room =
        tileWidth -
        2 * _padding -
        _width('${count.count}', _numberStyle, scaler) -
        _numberGap;
    return _width(count.label, _labelStyle, scaler) <= room;
  }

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

    // Read as one item, for example "2 New reports".
    return MergeSemantics(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _padding,
          vertical: isCompact ? _compactPadding : _padding,
        ),
        decoration: BoxDecoration(
          color: statusCount.status.backgroundColor,
          borderRadius: BorderRadius.circular(PersonnelSizes.cardRadius),
        ),
        child: isCompact
            ? Row(
                children: [
                  number,
                  const SizedBox(width: _numberGap),
                  Expanded(child: label),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [number, label],
              ),
      ),
    );
  }
}
