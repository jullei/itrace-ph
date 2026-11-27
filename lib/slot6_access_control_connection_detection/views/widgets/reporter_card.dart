import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/reporter_view.dart';
import 'card_label.dart';
import 'whole_words_text.dart';

/// Who reported, as far as the officer's role may see (Figma 6.7, 6.8).
///
/// For an anonymous reporter there are no details to show: the bars and
/// dots are drawn here, not taken from data. Screen readers hear "hidden"
/// or "protected", never the dots.
class ReporterCard extends StatelessWidget {
  const ReporterCard({super.key, required this.reporter});

  final ReporterView reporter;

  @override
  Widget build(BuildContext context) {
    final (String label, List<Widget> rows) = switch (reporter) {
      VisibleReporter(:final name, :final phone) => (
        'Reporter · Unmasked for your role',
        [
          _Row(
            label: 'Name',
            value: WholeWordsText(name, style: _valueStyle),
            spokenValue: name,
          ),
          _Row(
            label: 'Phone',
            value: WholeWordsText(phone, style: _valueStyle),
            // Read the masked digits as words, not as dots.
            spokenValue: phone.replaceAll(RegExp(r'•+'), 'hidden digits'),
          ),
        ],
      ),
      HiddenReporter() => (
        'Reporter · Officer view',
        const [
          _Row(label: 'Name', value: _Bar(width: 90), status: 'Hidden'),
          _Row(label: 'Reporter ID', value: _Bar(width: 64), status: 'Hidden'),
          _Row(
            label: 'Phone',
            value: _Dots('•••• ••• ••••'),
            status: 'Protected',
          ),
          _Row(
            label: 'Email',
            value: _Dots('•••••@••••.•••'),
            status: 'Protected',
          ),
        ],
      ),
    };
    final bool hasLines = reporter is HiddenReporter;

    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardLabel(label),
          const SizedBox(height: PersonnelSizes.space4),
          for (int i = 0; i < rows.length; i++) ...[
            // Figma 6.8 draws a line between rows; 6.7 does not.
            if (i > 0 && hasLines)
              const Divider(height: 1, color: AppColors.softGrey),
            rows[i],
          ],
        ],
      ),
    );
  }
}

final TextStyle _valueStyle = PersonnelTextStyles.action.copyWith(
  color: AppColors.textDark,
  fontWeight: FontWeight.w700,
);

/// One detail: label, value, and for anonymous reporters its status.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    this.status,
    this.spokenValue,
  });

  final String label;
  final Widget value;

  /// "Hidden" or "Protected".
  final String? status;

  /// What screen readers say for a visible value.
  final String? spokenValue;

  /// Figma: values start 114 px after the label's start.
  static const double _labelWidth = 102;

  @override
  Widget build(BuildContext context) {
    // A hidden or protected value is never read out, only its status.
    final String spoken = status != null
        ? '$label: ${status!.toLowerCase()}'
        : '$label: ${spokenValue ?? ''}';
    final TextStyle labelStyle = PersonnelTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    final TextStyle statusStyle = PersonnelTextStyles.pill.copyWith(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w700,
    );
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double labelWidth = _textWidth(label, labelStyle, scaler);
    final double statusWidth = status == null
        ? 0
        : _textWidth(status!, statusStyle, scaler) + PersonnelSizes.space12;

    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PersonnelSizes.space8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            final Widget statusText = Text(status ?? '', style: statusStyle);

            // One line, as in Figma: label column, value, status at the
            // right edge. Only while each part has room.
            final bool fitsOneLine =
                labelWidth <= _labelWidth - PersonnelSizes.space8 &&
                width - _labelWidth - statusWidth >= _minValueWidth;
            if (fitsOneLine) {
              return Row(
                children: [
                  SizedBox(
                    width: _labelWidth,
                    child: Text(label, style: labelStyle),
                  ),
                  Expanded(
                    child: Align(alignment: Alignment.centerLeft, child: value),
                  ),
                  if (status != null) ...[
                    const SizedBox(width: PersonnelSizes.space12),
                    statusText,
                  ],
                ],
              );
            }

            // Otherwise the label goes above, and the status goes under
            // the value if it does not fit beside it.
            final bool statusBeside = width - statusWidth >= _minValueWidth;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: PersonnelSizes.space4,
              children: [
                Text(label, style: labelStyle),
                if (status != null && statusBeside)
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: value,
                        ),
                      ),
                      const SizedBox(width: PersonnelSizes.space12),
                      statusText,
                    ],
                  )
                else ...[
                  Align(alignment: Alignment.centerLeft, child: value),
                  if (status != null) statusText,
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Room the value needs at least: the hidden-value bars are 64–90 wide.
  static const double _minValueWidth = 96;

  static double _textWidth(String text, TextStyle style, TextScaler scaler) {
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

/// Figma's black bar standing for a hidden value.
class _Bar extends StatelessWidget {
  const _Bar({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    // As tall as a line of text, so it scales with the user's text size.
    final double height = MediaQuery.textScalerOf(context).scale(14);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.textDark,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// Figma's dots standing for a protected value.
class _Dots extends StatelessWidget {
  const _Dots(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      WholeWordsText(text, style: _valueStyle);
}
