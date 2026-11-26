import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/progress_event.dart';

/// Events joined by a vertical rail, newest first. Figma 5.8.
class ProgressTimeline extends StatelessWidget {
  const ProgressTimeline({super.key, required this.events});

  static const double _markerWidth = 22;
  static const double _dotSize = 12;
  static const double _dotTop = 3;
  static const double _railWidth = 2;
  static const double _gap = 14;

  final List<ProgressEvent> events;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The rail runs the full height, so it stays lined up even when an
        // event's text wraps.
        Positioned(
          left: (_dotSize - _railWidth) / 2 + 1,
          top: _dotTop + 1,
          bottom: _dotTop + 1,
          width: _railWidth,
          child: const ColoredBox(color: AppColors.blushPink),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [for (final event in events) _EventRow(event: event)],
        ),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final ProgressEvent event;

  @override
  Widget build(BuildContext context) {
    final TextStyle metaStyle = AppTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    // Read as one item: title, description, then who and when.
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: ProgressTimeline._markerWidth,
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 1,
                  top: ProgressTimeline._dotTop,
                ),
                child: Container(
                  width: ProgressTimeline._dotSize,
                  height: ProgressTimeline._dotSize,
                  decoration: BoxDecoration(
                    color: AppColors.coralRed,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.pureWhite, width: 2),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Figma: 13 px semibold.
                Text(
                  event.title,
                  style: AppTextStyles.fileName.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                Text(event.description, style: metaStyle),
                Text(event.detailsLabel, style: metaStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
