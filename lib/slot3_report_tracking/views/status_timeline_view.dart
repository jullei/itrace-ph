import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/widgets/status_pill.dart';
import '../controllers/status_timeline_controller.dart';
import '../models/information_request.dart';
import '../models/timeline_row.dart';
import '../utils/tracking_breakpoints.dart';
import 'tracking_view_widgets.dart';

class StatusTimelineView extends StatefulWidget {
  const StatusTimelineView({super.key, required this.reportId, this.clock});
  final String reportId;
  final DateTime Function()? clock;
  @override
  State<StatusTimelineView> createState() => _StatusTimelineViewState();
}

class _StatusTimelineViewState extends State<StatusTimelineView> {
  late final StatusTimelineController c;
  @override
  void initState() {
    super.initState();
    c = StatusTimelineController(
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
      final bool ready = c.viewState == TimelineViewState.ready;
      return Stack(
        children: [
          Positioned.fill(
            child: TrackingPage(
              // The report title heads the page, with the reference and the
              // status pill under it.
              title: ready ? c.title : 'Status Timeline',
              subtitleWidget: ready ? _subtitle() : null,
              onBack: c.goBack,
              footer: ready ? _footer() : null,
              child: _body(),
            ),
          ),
          TrackingSheetOverlay(
            visible: c.withdrawSheet != WithdrawSheet.closed,
            onDismiss: c.closeWithdrawSheet,
            child: _withdrawSheet(),
          ),
        ],
      );
    },
  );

  // A Wrap, not a Row: on a small screen "ITP-2026-0118" plus the long
  // "Needs More Information" pill is wider than the header and used to
  // overflow. Now the pill drops to the next line when there is no room.
  Widget _subtitle() => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      Text(
        c.reference,
        style: AppType.small.copyWith(color: AppColors.textMuted),
      ),
      if (c.status != null) StatusPill(status: c.status!),
    ],
  );

  // ---- Body ----------------------------------------------------------------

  Widget _body() {
    switch (c.viewState) {
      case TimelineViewState.loading:
        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: const [
            TrackingSkeletonCard(lines: 5),
            SizedBox(height: 16),
            TrackingSkeletonCard(lines: 2),
          ],
        );
      case TimelineViewState.sessionExpired:
        return TrackingStatePanel.sessionExpired(onLogIn: c.logInAgain);
      case TimelineViewState.accessBlocked:
        return TrackingStatePanel.accessBlocked(onBack: c.backToMyReports);
      case TimelineViewState.error:
        return TrackingStatePanel.loadError(
          message: StatusTimelineController.unableToLoadMessage,
          onRetry: c.retry,
          withIcon: true,
        );
      case TimelineViewState.ready:
        return _timeline();
    }
  }

  Widget _timeline() {
    final List<TimelineRow> rows = c.rows;
    // From 700 px up: the steps on the left, request/rejection/details on
    // the right. On a phone everything stays in one column.
    final bool wide = TrackingBreakpoints.twoColumns(
      MediaQuery.sizeOf(context).width,
    );
    final Widget steps = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          // Progress: five segments and "Step 3 of 5 · Needs More Information".
          Row(
            children: [
              for (int i = 0; i < StatusTimelineController.totalSteps; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(
                      right: i == StatusTimelineController.totalSteps - 1
                          ? 0
                          : 4,
                    ),
                    decoration: BoxDecoration(
                      color: i < c.filledSegments
                          ? AppColors.deepBurgundy
                          : AppColors.softGrey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            c.stepLabel,
            style: AppType.caption.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),
          for (int i = 0; i < rows.length; i++)
            _row(rows[i], isLast: i == rows.length - 1),
      ],
    );
    final Widget side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.bannerMessage != null) ...[
          TrackingBanner(message: c.bannerMessage, tone: TrackingTone.success),
          const SizedBox(height: 16),
        ],
        if (c.rejection != null) ...[
          _rejectionCard(),
          const SizedBox(height: 16),
        ],
        _detailsCard(),
      ],
    );
    return RefreshIndicator(
      onRefresh: c.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: steps),
                const SizedBox(width: 24),
                Expanded(child: side),
              ],
            )
          else ...[
            steps,
            const SizedBox(height: 16),
            side,
          ],
        ],
      ),
    );
  }

  // ---- Stepper -------------------------------------------------------------

  Widget _row(TimelineRow row, {required bool isLast}) {
    final bool pending = row.state == TimelineRowState.pending;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                _node(row.state),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: AppColors.softGrey,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      row.title,
                      style: AppType.bodyStrong.copyWith(
                        color: pending
                            ? AppColors.warmGrey
                            : AppColors.textDark,
                      ),
                    ),
                  ),
                  if (row.detail != null)
                    Text(
                      row.detail!,
                      style: AppType.caption.copyWith(
                        color: pending
                            ? AppColors.warmGrey
                            : AppColors.textMuted,
                      ),
                    ),
                  if (row.note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        row.note!,
                        style: AppType.small.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  if (row.request != null) _requestCard(row.request!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _node(TimelineRowState state) {
    switch (state) {
      case TimelineRowState.done:
        return _circle(
          fill: AppColors.deepBurgundy,
          child: const Icon(Icons.check, size: 15, color: AppColors.pureWhite),
        );
      case TimelineRowState.awaiting:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.burgundy, width: 2.5),
            boxShadow: const [
              BoxShadow(color: AppColors.paleBlush, spreadRadius: 3),
            ],
          ),
        );
      case TimelineRowState.rejected:
        return _circle(
          fill: AppColors.deepBurgundy,
          child: const Icon(Icons.close, size: 15, color: AppColors.pureWhite),
        );
      case TimelineRowState.pending:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.warmGrey, width: 2),
          ),
        );
    }
  }

  Widget _circle({required Color fill, required Widget child}) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
    child: Center(child: child),
  );

  /// The pink card under an open "Needs More Information" step.
  Widget _requestCard(InformationRequest request) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.paleBlush,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reason: ${request.reason}',
          style: AppType.small.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          request.infoNeeded,
          style: AppType.small.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 6),
        Text(
          c.deadlineLabel(request),
          style: AppType.captionStrong.copyWith(color: AppColors.deepBurgundy),
        ),
      ],
    ),
  );

  // ---- Rejection and details ----------------------------------------------

  Widget _rejectionCard() {
    final rejection = c.rejection!;
    final TextStyle base = AppType.small.copyWith(color: AppColors.textDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Report Rejected',
            style: AppType.bodyStrong.copyWith(color: AppColors.deepBurgundy),
          ),
          const SizedBox(height: 6),
          Text('Reason: ${rejection.reason}', style: base),
          const SizedBox(height: 2),
          Text('Explanation: ${rejection.explanation}', style: base),
          const SizedBox(height: 8),
          Text(
            StatusTimelineController.rejectionFinalNote,
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard() => TrackingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Report details',
          style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 8),
        for (final d in c.detailRows) _detailRow(d.label, d.value),
      ],
    ),
  );

  Widget _detailRow(String label, String value) {
    // The Evidence row opens the Evidence List.
    final bool opensEvidence = label == 'Evidence' && c.canViewEvidence;
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: AppType.small.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppType.small.copyWith(
                color: opensEvidence
                    ? AppColors.burgundy
                    : AppColors.textDark,
                fontWeight: opensEvidence ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (opensEvidence)
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.burgundy,
            ),
        ],
      ),
    );
    return opensEvidence ? InkWell(onTap: c.viewEvidence, child: row) : row;
  }

  // ---- Pinned buttons ------------------------------------------------------

  Widget? _footer() {
    final List<Widget> buttons = [
      if (c.canAddEvidence)
        TrackingButton(label: 'Add More Evidence', onPressed: c.addMoreEvidence),
      if (c.canViewOutcome)
        TrackingButton(label: 'View Outcome', onPressed: c.viewOutcome),
      if (c.canStartNewReport)
        TrackingButton(
          label: 'Start a New Report',
          outlined: true,
          onPressed: c.startNewReport,
        ),
      if (c.canWithdraw)
        TrackingButton(
          label: 'Withdraw or Delete Report',
          outlined: true,
          onPressed: c.askWithdraw,
        ),
    ];
    return buttons.isEmpty ? null : TrackingFooter(children: buttons);
  }

  // ---- Withdraw sheet (four states) ---------------------------------------

  Widget _withdrawSheet() {
    switch (c.withdrawSheet) {
      case WithdrawSheet.closed:
        return const SizedBox.shrink();
      case WithdrawSheet.confirm:
      case WithdrawSheet.withdrawing:
      case WithdrawSheet.failed:
        final bool working = c.withdrawSheet == WithdrawSheet.withdrawing;
        final bool failed = c.withdrawSheet == WithdrawSheet.failed;
        return TrackingSheetBody(
          title: 'Withdraw this report?',
          message: 'The report will be removed from your reports.',
          children: [
            if (failed)
              const TrackingBanner(
                message:
                    'Unable to withdraw. Check your connection and try again.',
              ),
            TrackingButton(
              label: working ? 'Withdrawing…' : (failed ? 'Retry' : 'Withdraw'),
              destructive: true,
              enabled: !working,
              onPressed: c.confirmWithdraw,
            ),
            TrackingButton(
              label: 'Cancel',
              outlined: true,
              onPressed: c.closeWithdrawSheet,
            ),
          ],
        );
      case WithdrawSheet.cannotWithdraw:
        return TrackingSheetBody(
          title: "Can't Withdraw",
          message:
              'This report is now ${c.status?.label ?? 'being handled'} and can no longer be withdrawn or deleted.',
          children: [
            TrackingButton(
              label: 'Back to Status Timeline',
              onPressed: c.closeWithdrawSheet,
            ),
          ],
        );
    }
  }
}
