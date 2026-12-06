import 'package:flutter/material.dart';
import '../controllers/report_outcome_controller.dart';
import 'tracking_view_widgets.dart';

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
    builder: (context, _) => TrackingPage(
      title: 'Report Outcome',
      subtitle: c.subtitle,
      onBack: c.goBack,
      child: _body(),
    ),
  );
  Widget _body() {
    if (c.outcome == null)
      return c.hasLoadError
          ? TrackingStatePanel(
              title: 'Unable to load this report',
              message: ReportOutcomeController.unableToLoadMessage,
              buttonLabel: 'Retry',
              onPressed: c.retry,
            )
          : c.isSessionExpired
          ? TrackingStatePanel(
              title: 'Session expired',
              message: 'Please log in again.',
              buttonLabel: 'Log in again',
              onPressed: c.logInAgain,
            )
          : c.isAccessBlocked
          ? TrackingStatePanel(
              title: 'Access Blocked',
              message: 'This report is not available.',
              buttonLabel: 'Back to My Reports',
              onPressed: c.backToMyReports,
            )
          : const Center(child: CircularProgressIndicator());
    return TrackingBody(
      children: [
        TrackingTag('Resolved'),
        Text(
          c.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        Text(c.subtitle, style: const TextStyle(color: Colors.grey)),
        TrackingCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Outcome',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(c.message),
            ],
          ),
        ),
        Text('Submitted: ${c.submittedLabel}'),
        Text('Resolved: ${c.resolvedLabel}'),
        TrackingCard(
          color: const Color(0xFFF7F9FB),
          child: Text(ReportOutcomeController.reminder),
        ),
        TrackingButton(
          label: 'View Timeline',
          outlined: true,
          onPressed: c.viewTimeline,
        ),
        TextButton(
          onPressed: c.openReportingGuide,
          child: const Text('Reporting Guide'),
        ),
      ],
    );
  }
}
