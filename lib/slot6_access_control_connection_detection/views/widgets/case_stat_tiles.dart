import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../models/incident_case.dart';

/// The case's three numbers, as in Figma 6.6: reports, anonymous reports
/// and date span. All are worked out from the reports.
class CaseStatTiles extends StatelessWidget {
  const CaseStatTiles({super.key, required this.incidentCase});

  final IncidentCase incidentCase;

  static const double _gap = PersonnelSizes.space8;

  /// Figma: 20 px bold numbers, 17 px for the date span.
  static const TextStyle _numberStyle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 24 / 20,
    letterSpacing: 0,
  );

  List<_Stat> get _stats => [
    _Stat(
      value: '${incidentCase.reportCount}',
      label: 'Reports',
      fill: AppColors.pureWhite,
      valueColor: AppColors.textDark,
      valueSize: 20,
    ),
    _Stat(
      value: '${incidentCase.anonymousCount}',
      label: 'Anonymous',
      fill: AppColors.cream,
      valueColor: AppColors.burgundy,
      valueSize: 20,
    ),
    _Stat(
      value: incidentCase.dateSpanLabel,
      label: 'Date span',
      fill: AppColors.successTint,
      valueColor: AppColors.textDark,
      valueSize: 17,
    ),
  ];

  /// Whether every word fits in a tile a third as wide as [width].
  bool _fitsInRow(BuildContext context, double width) {
    final double room = (width - 2 * _gap) / 3 - 2 * PersonnelSizes.cardPadding;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    for (final stat in _stats) {
      for (final (text, style) in [
        (stat.value, stat.valueStyle),
        (stat.label, PersonnelTextStyles.meta),
      ]) {
        for (final word in text.split(' ')) {
          final TextPainter painter = TextPainter(
            text: TextSpan(text: word, style: style),
            textScaler: scaler,
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          final double wordWidth = painter.width;
          painter.dispose();
          if (wordWidth > room) return false;
        }
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final List<Widget> tiles = [for (final stat in _stats) _Tile(stat)];
        // With very large text, one tile under another.
        if (!_fitsInRow(context, constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: tiles,
          );
        }
        // All three as tall as the tallest.
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [for (final tile in tiles) Expanded(child: tile)],
          ),
        );
      },
    );
  }
}

class _Stat {
  const _Stat({
    required this.value,
    required this.label,
    required this.fill,
    required this.valueColor,
    required this.valueSize,
  });

  final String value;
  final String label;
  final Color fill;
  final Color valueColor;
  final double valueSize;

  TextStyle get valueStyle =>
      CaseStatTiles._numberStyle.copyWith(fontSize: valueSize);
}

class _Tile extends StatelessWidget {
  const _Tile(this.stat);

  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${stat.value} ${stat.label}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
        decoration: BoxDecoration(
          color: stat.fill,
          borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
          border: Border.all(color: AppColors.softGrey),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              stat.value,
              style: stat.valueStyle.copyWith(color: stat.valueColor),
            ),
            const SizedBox(height: PersonnelSizes.space2),
            Text(
              stat.label,
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
