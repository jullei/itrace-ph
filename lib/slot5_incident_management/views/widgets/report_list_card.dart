import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/widgets/status_pill.dart';
import '../../models/incident_report.dart';
import 'shadow_card.dart';

/// Report card for the Incident Reports and Incident Records lists (Figma
/// 5.2 and 5.10), and the dashboard's latest reports (Figma 5.1).
///
/// The whole card is one button. Its action label is only text.
class ReportListCard extends StatelessWidget {
  /// Figma 5.2 / 5.10: category and status pills, then the title, a
  /// one-line excerpt, the numbers, date and reporter, and the files.
  const ReportListCard({
    super.key,
    required this.report,
    required this.onTap,
    this.actionLabel = 'Review Report',
    this.incidentNumber,
  }) : _isLatest = false,
       categoryLabel = null;

  /// Figma 5.1 "Latest submitted": the status and reference, then the
  /// title, category, date and reporter, a one-line excerpt and the files.
  const ReportListCard.latest({
    super.key,
    required this.report,
    required this.onTap,
    this.categoryLabel,
  }) : _isLatest = true,
       actionLabel = 'Review Report',
       incidentNumber = null;

  final IncidentReport report;
  final VoidCallback onTap;
  final String actionLabel;

  /// Shown after the reference, for reports that became incidents (5.10).
  final String? incidentNumber;

  /// Replaces the report's category on the dashboard, for example a
  /// shorter name.
  final String? categoryLabel;

  final bool _isLatest;

  /// Space between listed cards, as in Figma 5.2 and 5.10.
  static const double listGap = 12.66;

  /// Non-breaking spaces keep a date on one line.
  String get _date => report.dateLabel.replaceAll(' ', ' ');

  static const TextStyle _muted = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.textMuted,
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: _isLatest ? _buildLatest() : _buildListed(),
    );
  }

  Widget _files(TextStyle style) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/icons/files.png',
          width: 12,
          height: 12,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 4),
        Flexible(child: Text(report.filesLabel, style: style)),
      ],
    );
  }

  /// Files on the left, the action on the right. The action moves under
  /// the files when there is no room beside them.
  Widget _footer(TextStyle filesStyle, FontWeight actionWeight) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        _files(filesStyle),
        Text(
          actionLabel,
          style: _muted.copyWith(
            height: 15 / 12,
            fontWeight: actionWeight,
            color: AppColors.burgundy,
          ),
        ),
      ],
    );
  }

  /// One line cut with "…", as in Figma. Screen readers get all of it.
  Widget _excerpt(TextStyle style) {
    return Text(
      report.description,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  Widget _buildLatest() {
    return ShadowCard(
      padding: 12,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              StatusPill(status: report.status),
              Text(report.reference, style: _muted),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            report.title,
            style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 2),
          Text(
            [
              categoryLabel ?? report.category,
              _date,
              report.reporterName,
            ].join(' · '),
            style: _muted,
          ),
          const SizedBox(height: 6),
          _excerpt(_muted),
          const SizedBox(height: 8),
          _footer(_muted, FontWeight.w700),
        ],
      ),
    );
  }

  Widget _buildListed() {
    final TextStyle small = _muted.copyWith(height: 13.715 / 12);

    // Figma draws these cards 5 px in from the list's edges.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: ShadowCard(
        padding: 12.66,
        radius: 16.88,
        border: const BorderSide(color: AppColors.softGrey),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4.22,
          children: [
            Wrap(
              spacing: 6.33,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InfoPill(label: report.category),
                StatusPill(status: report.status),
              ],
            ),
            Text(
              report.title,
              style: AppTextStyles.itemTitle.copyWith(
                fontSize: 13.715,
                height: 16.88 / 13.715,
                color: AppColors.textDark,
              ),
            ),
            _excerpt(_muted.copyWith(fontSize: 12.66, height: 15.825 / 12.66)),
            Text(
              [
                report.reference,
                ?incidentNumber,
                _date,
                report.reporterName,
              ].join(' · '),
              style: small,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4.22),
              child: _footer(small, FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
