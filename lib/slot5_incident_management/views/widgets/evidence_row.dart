import 'dart:math';

import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../models/evidence_file.dart';
import 'evidence_tile.dart';

/// A file name that may wrap only after "_" or before its extension.
///
/// File names have no spaces, so without this they break at any letter.
/// The added zero-width spaces are invisible.
const String _breakHere = '\u200B';

String fileNameWithBreaks(String name) {
  final String withUnderscores = name.replaceAll('_', '_$_breakHere');
  final int dot = withUnderscores.lastIndexOf('.');
  if (dot <= 0) return withUnderscores;
  return '${withUnderscores.substring(0, dot)}$_breakHere'
      '${withUnderscores.substring(dot)}';
}

/// One file row inside the Evidence Review card (hi-fi 5.4): a 40 x 40 tint
/// tile with the file type, the file name, "PNG · Uploaded Nov 21, 2026",
/// and an outlined "View" button (65 x 31).
///
/// The whole row is one button that opens the preview.
class EvidenceRow extends StatelessWidget {
  const EvidenceRow({super.key, required this.file, required this.onView});

  static const double _thumbnailSize = 40;
  static const double viewWidth = 65;
  static const double viewHeight = 31;

  final EvidenceFile file;
  final VoidCallback onView;

  /// Non-breaking spaces keep the date on one line.
  String get _meta =>
      '${file.type} · Uploaded ${file.uploadedLabel.replaceAll(' ', '\u00A0')}';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      // Includes the type, which is shown only in the tile.
      label:
          'View ${file.name}, ${file.type}, uploaded ${file.uploadedLabel}'
          '${file.addedAfterRequest ? ', added after request' : ''}',
      excludeSemantics: true,
      // Same action as a tap, for screen readers.
      onTap: onView,
      child: InkWell(
        onTap: onView,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PersonnelSizes.cardPadding,
            vertical: PersonnelSizes.space8,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48 - 2 * 8),
            child: _buildContent(context),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle nameStyle = AppTextStyles.fileName.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    );
    final TextStyle metaStyle = PersonnelTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );
    final TextStyle tileStyle = EvidenceTile.labelStyle.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
    );

    // The tile widens if large text needs it, so "PNG" never breaks.
    final double tileWidth = max(
      _thumbnailSize,
      _width(file.type, tileStyle, scaler) + 2 * EvidenceTile.padding,
    );

    final Widget viewButton = Container(
      constraints: const BoxConstraints(
        minWidth: viewWidth,
        minHeight: viewHeight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.burgundy, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'View',
        style: PersonnelTextStyles.action.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.burgundy,
        ),
      ),
    );

    final Widget info = Row(
      children: [
        Container(
          width: tileWidth,
          height: _thumbnailSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.paleBlush,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(file.type, style: tileStyle),
        ),
        const SizedBox(width: PersonnelSizes.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(fileNameWithBreaks(file.name), style: nameStyle),
              Text(_meta, style: metaStyle),
              if (file.addedAfterRequest)
                Text(
                  'Added after request',
                  style: metaStyle.copyWith(
                    color: AppColors.burgundy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    // Very large text: the button goes under the text so nothing breaks
    // inside a word or a date.
    if (scaler.scale(10) > 15) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          info,
          const SizedBox(height: PersonnelSizes.space8),
          viewButton,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: info),
        const SizedBox(width: PersonnelSizes.space8),
        viewButton,
      ],
    );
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
}
