import 'dart:math';

import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../models/evidence_file.dart';
import 'evidence_tile.dart';
import 'shadow_card.dart';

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

/// Card for one evidence file. The whole card is one button that opens the
/// preview.
class EvidenceRow extends StatelessWidget {
  const EvidenceRow({super.key, required this.file, required this.onView});

  static const double _thumbnailSize = 44;

  final EvidenceFile file;
  final VoidCallback onView;

  /// Non-breaking spaces keep the date on one line.
  String get _date => file.uploadedLabel.replaceAll(' ', '\u00A0');

  String get _uploaded => 'Uploaded $_date';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      // Includes the type, which is shown only in the tile.
      label: 'View ${file.name}, ${file.type}, uploaded ${file.uploadedLabel}',
      excludeSemantics: true,
      // Same action as a tap, for screen readers.
      onTap: onView,
      child: ShadowCard(
        padding: PersonnelSizes.cardPadding,
        onTap: onView,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight:
                PersonnelSizes.tapTarget - 2 * PersonnelSizes.cardPadding,
          ),
          child: LayoutBuilder(builder: _buildContent),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BoxConstraints constraints) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle nameStyle = AppTextStyles.fileName.copyWith(
      color: AppColors.textDark,
    );
    final TextStyle metaStyle = PersonnelTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );
    final TextStyle viewStyle = PersonnelTextStyles.action.copyWith(
      color: AppColors.burgundy,
    );

    // The tile widens if large text needs it, so "PNG" never breaks.
    final double tileWidth = max(
      _thumbnailSize,
      _width(file.type, EvidenceTile.labelStyle, scaler) +
          2 * EvidenceTile.padding,
    );
    // "View" moves below the date if a piece of the name, or the date,
    // would not fit beside it. Pieces are the parts between allowed breaks.
    final double room =
        constraints.maxWidth -
        tileWidth -
        PersonnelSizes.space12 -
        PersonnelSizes.space8 -
        _width('View', viewStyle, scaler);
    final bool isViewBeside =
        fileNameWithBreaks(file.name)
            .split(_breakHere)
            .every((piece) => _width(piece, nameStyle, scaler) <= room) &&
        _width(_date, metaStyle, scaler) <= room;

    final Widget view = Text('View', style: viewStyle);

    return Row(
      children: [
        SizedBox(
          width: tileWidth,
          child: EvidenceTile(label: file.type, minHeight: _thumbnailSize),
        ),
        const SizedBox(width: PersonnelSizes.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(fileNameWithBreaks(file.name), style: nameStyle),
              Text(_uploaded, style: metaStyle),
              if (!isViewBeside) ...[
                const SizedBox(height: PersonnelSizes.space4),
                view,
              ],
            ],
          ),
        ),
        if (isViewBeside) ...[
          const SizedBox(width: PersonnelSizes.space8),
          view,
        ],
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
