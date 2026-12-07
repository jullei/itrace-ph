import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/report_outcome_controller.dart';
import 'tracking_view_widgets.dart';

/// Outcome of a Resolved report.
class ReportOutcomeView extends StatefulWidget {
  const ReportOutcomeView({super.key, required this.reportId, this.clock});
  final String reportId;
  final DateTime Function()? clock;
  @override
  State<ReportOutcomeView> createState() => _ReportOutcomeViewState();
}

class _ReportOutcomeViewState extends State<ReportOutcomeView> {
  late final ReportOutcomeController c;
  @override
  void initState() {
    super.initState();
    c = ReportOutcomeController(
      Navigator.of(context),
      widget.reportId,
      clock: widget.clock,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final bool ready = c.outcome != null;
      return TrackingPage(
        // The report title heads the page once loaded; "Outcome" before.
        title: ready ? c.title : 'Outcome',
        subtitle: ready ? c.subtitle : null,
        onBack: c.goBack,
        footer: ready ? _footer() : null,
        child: _body(ready),
      );
    },
  );

  Widget _body(bool ready) {
    if (!ready) {
      if (c.hasLoadError) {
        return TrackingStatePanel.loadError(
          message: ReportOutcomeController.unableToLoadMessage,
          onRetry: c.retry,
          withIcon: true,
        );
      }
      if (c.isSessionExpired) {
        return TrackingStatePanel.sessionExpired(onLogIn: c.logInAgain);
      }
      if (c.isAccessBlocked) {
        return TrackingStatePanel.accessBlocked(onBack: c.backToMyReports);
      }
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: const [
          TrackingSkeletonCard(lines: 5),
          SizedBox(height: 12),
          TrackingSkeletonCard(lines: 2),
        ],
      );
    }
    final TextStyle label = AppType.caption.copyWith(color: AppColors.textMuted);
    final TextStyle value = AppType.caption.copyWith(color: AppColors.textDark);
    Widget row(String l, String v) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l, style: label),
          Flexible(
            child: Text(v, textAlign: TextAlign.end, style: value),
          ),
        ],
      ),
    );
    return TrackingBody(
      children: [
        TrackingResponsiveColumns(
          children: [
        TrackingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const TrackingTag.success('Resolved'),
                  Text(c.resolvedChipDate, style: label),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                c.title,
                style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
              ),
              row('Category', c.categoryLabel),
              row('Submitted', c.submittedLabel),
              row('Resolved', c.resolvedLabel),
            ],
          ),
        ),
        TrackingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Outcome',
                style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
              ),
              const SizedBox(height: 8),
              Text(
                c.message,
                style: AppType.small.copyWith(
                  color: AppColors.textDark,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
          ],
        ),
      ],
    );
  }

  Widget _footer() => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: TrackingBanner(
            message: ReportOutcomeController.reminder,
            tone: TrackingTone.notice,
          ),
        ),
        TrackingFooter(
          children: [
            TrackingButton(label: 'View Timeline', onPressed: c.viewTimeline),
            TrackingButton(
              label: 'Reporting Guide',
              outlined: true,
              onPressed: c.openReportingGuide,
            ),
          ],
        ),
      ],
    ),
  );
}
