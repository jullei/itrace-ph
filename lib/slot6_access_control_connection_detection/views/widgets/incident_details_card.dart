import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/report_access.dart';
import 'card_label.dart';

/// What happened: account, date and description (Figma 6.7 and 6.8).
class IncidentDetailsCard extends StatelessWidget {
  const IncidentDetailsCard({
    super.key,
    required this.report,
    required this.label,
  });

  final ReportAccess report;

  /// "Incident details", or "Incident details · Visible" in 6.8.
  final String label;

  static const double _gap = PersonnelSizes.space8;

  static final TextStyle _valueStyle = PersonnelTextStyles.pill.copyWith(
    color: AppColors.textDark,
    fontWeight: FontWeight.w700,
  );

  /// Whether every word fits in a box half as wide as [width].
  bool _fitsSideBySide(BuildContext context, double width) {
    final double room = (width - _gap) / 2 - 2 * PersonnelSizes.cardPadding;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    for (final (text, style) in [
      ('Account', PersonnelTextStyles.meta),
      (report.account, _valueStyle),
      ('Date', PersonnelTextStyles.meta),
      ...report.longDate.split(' ').map((word) => (word, _valueStyle)),
    ]) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: scaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final double width = painter.width;
      painter.dispose();
      if (width > room) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final Widget account = _Box(label: 'Account', value: report.account);
    final Widget date = _Box(label: 'Date', value: report.longDate);

    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardLabel(label),
          const SizedBox(height: PersonnelSizes.space8),
          LayoutBuilder(
            builder: (context, constraints) {
              // With very large text, one box under the other.
              if (!_fitsSideBySide(context, constraints.maxWidth)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [account, date],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    Expanded(child: account),
                    Expanded(child: date),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: PersonnelSizes.space8),
          Text(
            report.description,
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cream box with a small label and a bold value.
class _Box extends StatelessWidget {
  const _Box({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            Text(value, style: IncidentDetailsCard._valueStyle),
          ],
        ),
      ),
    );
  }
}
