import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Label standing in for an evidence picture, as drawn in Figma.
class EvidenceTile extends StatelessWidget {
  const EvidenceTile({super.key, required this.label, this.minHeight = 64});

  /// Deep Burgundy is readable on pink; Burgundy is not.
  static final TextStyle labelStyle = AppTextStyles.navLabel.copyWith(
    color: AppColors.deepBurgundy,
    fontWeight: FontWeight.w600,
  );

  /// Space around the label.
  static const double padding = 4;

  final String label;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Grows if the label needs more room.
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.all(padding),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.blushPink,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label, textAlign: TextAlign.center, style: labelStyle),
    );
  }
}

/// Evidence tiles side by side, plus a "+1 more" tile for files without one.
///
/// If a word would not fit in its tile, the tiles go two per row, or one per
/// row, so no word is broken.
class EvidenceTileRow extends StatelessWidget {
  const EvidenceTileRow({
    super.key,
    required this.labels,
    required this.moreCount,
  });

  static const double _gap = 8;

  final List<String> labels;

  /// Files without their own tile.
  final int moreCount;

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final List<String> texts = [
      ...labels,
      if (moreCount > 0) '+$moreCount more',
    ];
    final List<Widget> tiles = [
      for (final label in labels) EvidenceTile(label: label),
      // Not tappable: "Review all" opens every file.
      if (moreCount > 0)
        Semantics(
          label: '$moreCount more ${moreCount == 1 ? 'file' : 'files'}',
          excludeSemantics: true,
          child: EvidenceTile(label: '+$moreCount more'),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        bool fits(int perRow) {
          final double room =
              (constraints.maxWidth - _gap * (perRow - 1)) / perRow -
              2 * EvidenceTile.padding;
          return texts.every(
            (text) =>
                text.split(' ').every((word) => _width(word, scaler) <= room),
          );
        }

        final int perRow = fits(tiles.length)
            ? tiles.length
            : fits(2)
            ? 2
            : 1;

        return Column(
          spacing: _gap,
          children: [
            for (int i = 0; i < tiles.length; i += perRow)
              // IntrinsicHeight keeps the tiles equally tall if a label wraps.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (int j = i; j < i + perRow; j++)
                      Expanded(
                        child: j < tiles.length
                            ? tiles[j]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  static double _width(String text, TextScaler scaler) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: EvidenceTile.labelStyle),
      textScaler: scaler,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }
}
