import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/comparison_field.dart';
import '../../models/comparison_verdict.dart';

/// Colors of each verdict, from Figma 6.2.
extension ComparisonVerdictColors on ComparisonVerdict {
  Color get color => switch (this) {
    ComparisonVerdict.match ||
    ComparisonVerdict.close => AppColors.successGreen,
    ComparisonVerdict.partial ||
    ComparisonVerdict.similar => AppColors.warningText,
    ComparisonVerdict.different => AppColors.textMuted,
  };
}

/// The fields of both reports, row by row, as in Figma 6.2.
///
/// Matching values are highlighted in Cream. Each verdict is also written
/// out, so color is never the only sign.
class ComparisonTable extends StatelessWidget {
  const ComparisonTable({super.key, required this.fields});

  final List<ComparisonField> fields;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      verticalPadding: PersonnelSizes.space4,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < fields.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.softGrey),
            ComparisonRow(field: fields[i]),
          ],
        ],
      ),
    );
  }
}

/// One field: its label and verdict, then the two values.
class ComparisonRow extends StatelessWidget {
  const ComparisonRow({super.key, required this.field});

  final ComparisonField field;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          '${field.label}, ${field.verdictText}. '
          'This report: ${field.thisValue}. '
          'Suggested match: ${field.matchValue}.',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PersonnelSizes.space8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: PersonnelSizes.space8,
              runSpacing: PersonnelSizes.space2,
              children: [
                Text(
                  field.label,
                  style: PersonnelTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  field.verdictText,
                  style: PersonnelTextStyles.pill.copyWith(
                    color: field.verdict.color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: PersonnelSizes.space6),
            _Values(field: field),
          ],
        ),
      ),
    );
  }
}

/// Two columns while every word fits; otherwise one value under the other,
/// each with a small label.
class _Values extends StatelessWidget {
  const _Values({required this.field});

  final ComparisonField field;

  static const double _gap = PersonnelSizes.space8;

  /// Space on each side of a value, inside its highlight.
  static const double _inset = 10;

  TextStyle get _style => PersonnelTextStyles.meta.copyWith(
    color: AppColors.textDark,
    fontWeight: field.verdict.isMatch ? FontWeight.w700 : FontWeight.w400,
  );

  /// Whether every word of both values fits in a column of [width].
  bool _fitsInColumns(BuildContext context, double width) {
    final double room = (width - _gap) / 2 - 2 * _inset;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    for (final value in [field.thisValue, field.matchValue]) {
      for (final word in value.split(RegExp(r'\s+'))) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: word, style: _style),
          textScaler: scaler,
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        final double wordWidth = painter.width;
        painter.dispose();
        if (wordWidth > room) return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_fitsInColumns(context, constraints.maxWidth)) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _value(field.thisValue)),
                const SizedBox(width: _gap),
                Expanded(child: _value(field.matchValue)),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label('This report'),
            _value(field.thisValue),
            const SizedBox(height: PersonnelSizes.space6),
            _label('Suggested match'),
            _value(field.matchValue),
          ],
        );
      },
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(left: _inset, bottom: PersonnelSizes.space2),
    child: Text(
      text,
      style: PersonnelTextStyles.meta.copyWith(color: AppColors.textMuted),
    ),
  );

  Widget _value(String text) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: field.verdict.isMatch ? AppColors.cream : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _inset, vertical: 6),
        child: Text(text, style: _style),
      ),
    );
  }
}
