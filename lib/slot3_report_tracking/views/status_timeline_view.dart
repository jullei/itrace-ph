import 'package:flutter/material.dart';
import '../controllers/status_timeline_controller.dart';
import '../models/timeline_row.dart';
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
    builder: (context, _) => TrackingPage(
      title: 'Status Timeline',
      subtitle: c.reference,
      onBack: c.goBack,
      child: _body(),
    ),
  );
  Widget _body() {
    if (c.viewState == TimelineViewState.loading)
      return const TrackingStatePanel(
        title: 'Loading report',
        message: 'Please wait...',
      );
    if (c.viewState == TimelineViewState.sessionExpired)
      return TrackingStatePanel(
        title: 'Session expired',
        message: 'Please log in again.',
        buttonLabel: 'Log in again',
        onPressed: c.logInAgain,
      );
    if (c.viewState == TimelineViewState.accessBlocked)
      return TrackingStatePanel(
        title: 'Access Blocked',
        message: 'This report is not available to your account.',
        buttonLabel: 'Back to My Reports',
        onPressed: c.backToMyReports,
      );
    if (c.viewState == TimelineViewState.error)
      return TrackingStatePanel(
        title: 'Unable to load this report',
        message: StatusTimelineController.unableToLoadMessage,
        buttonLabel: 'Retry',
        onPressed: c.retry,
      );
    return RefreshIndicator(
      onRefresh: c.refresh,
      child: TrackingBody(
        children: [
          Text(
            c.title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TrackingTag(c.status?.label ?? ''),
          const SizedBox(height: 12),
          Text(c.stepLabel),
          const SizedBox(height: 10),
          Row(
            children: List.generate(
              5,
              (i) => Expanded(
                child: Container(
                  height: 6,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: i < c.filledSegments
                        ? const Color(0xFF176B5B)
                        : const Color(0xFFE6EAF0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
          if (c.bannerMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TrackingCard(child: Text(c.bannerMessage!)),
            ),
          const SizedBox(height: 18),
          const Text(
            'Report Progress',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          for (final row in c.rows) _timelineRow(row),
          if (c.rejection != null)
            TrackingCard(
              color: const Color(0xFFFFF5F4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TrackingTag('Rejected', color: Colors.red),
                  const SizedBox(height: 8),
                  Text((c.rejection as dynamic).reason ?? ''),
                  Text((c.rejection as dynamic).explanation ?? ''),
                  const SizedBox(height: 8),
                  const Text(StatusTimelineController.rejectionFinalNote),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'Report Details',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          TrackingCard(
            child: Column(
              children: [
                for (final d in c.detailRows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 100,
                          child: Text(
                            d.label,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                        Expanded(child: Text(d.value)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (c.canViewEvidence) ...[
            const SizedBox(height: 12),
            TrackingButton(
              label: 'View Evidence',
              outlined: true,
              onPressed: c.viewEvidence,
            ),
          ],
          if (c.canAddEvidence) ...[
            const SizedBox(height: 10),
            TrackingButton(
              label: 'Add More Evidence',
              onPressed: c.addMoreEvidence,
            ),
          ],
          if (c.canViewOutcome) ...[
            const SizedBox(height: 10),
            TrackingButton(label: 'View Outcome', onPressed: c.viewOutcome),
          ],
          if (c.canStartNewReport) ...[
            const SizedBox(height: 10),
            TrackingButton(
              label: 'Start a New Report',
              onPressed: c.startNewReport,
            ),
          ],
          if (c.canWithdraw) ...[
            const SizedBox(height: 10),
            TrackingButton(
              label: 'Withdraw or Delete Report',
              outlined: true,
              onPressed: c.askWithdraw,
            ),
          ],
        ],
      ),
    );
  }

  Widget _timelineRow(TimelineRow row) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.circle, size: 12, color: Color(0xFF176B5B)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: row.state == TimelineRowState.pending
                      ? Colors.grey
                      : const Color(0xFF17233A),
                ),
              ),if (row.detail != null)
                Text(row.detail!,
                style: const TextStyle(color: Colors.grey),
                ),
              if (row.note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(row.note!),
                ),
              if (row.request != null)
                TrackingCard(child: Text('More information requested')),
            ],
          ),
        ),
      ],
    ),
  );
}
