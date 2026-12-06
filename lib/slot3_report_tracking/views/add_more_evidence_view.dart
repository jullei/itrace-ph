import 'package:flutter/material.dart';
import '../controllers/add_more_evidence_controller.dart';
import 'tracking_view_widgets.dart';
import '../models/evidence_sent.dart';

class AddMoreEvidenceView extends StatefulWidget {
  const AddMoreEvidenceView({super.key, required this.reportId, this.clock});
  final String reportId;
  final DateTime Function()? clock;
  @override
  State<AddMoreEvidenceView> createState() => _AddMoreEvidenceViewState();
}

class _AddMoreEvidenceViewState extends State<AddMoreEvidenceView> {
  late final AddMoreEvidenceController c;
  @override
  void initState() {
    super.initState();
    c = AddMoreEvidenceController(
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
    builder: (context, _) => PopScope(
      canPop: !c.hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) c.cancel();
      },
      child: TrackingPage(
        title: 'Add More Evidence',
        subtitle: c.reference,
        onBack: c.cancel,
        child: _body(),
      ),
    ),
  );
  Widget _body() {
    switch (c.stage) {
      case AddEvidenceStage.loading:
        return const Center(child: CircularProgressIndicator());
      case AddEvidenceStage.loadError:
        return TrackingStatePanel(
          title: 'Unable to load this report',
          message: AddMoreEvidenceController.unableToLoadMessage,
          buttonLabel: 'Retry',
          onPressed: c.retry,
        );
      case AddEvidenceStage.sessionExpired:
        return TrackingStatePanel(
          title: 'Session expired',
          message: 'Please log in again.',
          buttonLabel: 'Log in again',
          onPressed: c.logInAgain,
        );
      case AddEvidenceStage.accessBlocked:
        return TrackingStatePanel(
          title: 'Access Blocked',
          message: 'This report is not available.',
          buttonLabel: 'Back to My Reports',
          onPressed: c.goToMyReports,
        );
      case AddEvidenceStage.deadlinePassed:
        return TrackingStatePanel(
          title: 'The response deadline has passed.',
          message: AddMoreEvidenceController.deadlinePassedDetail,
          buttonLabel: 'Back to Status Timeline',
          onPressed: c.backToTimeline,
        );
      case AddEvidenceStage.noLongerNeeded:
        return TrackingStatePanel(
          title: AddMoreEvidenceController.noLongerNeededMessage,
          message: AddMoreEvidenceController.nothingSavedMessage,
          buttonLabel: 'Back to Status Timeline',
          onPressed: c.backToTimeline,
        );
      case AddEvidenceStage.sent:
        return TrackingBody(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF176B5B), size: 54),
            const Text(
              'Evidence Sent',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            Text(c.sentSummary),
            Text(c.sentStatusLine),
            TrackingButton(label: 'View Report', onPressed: c.viewReport),
            TextButton(
              onPressed: c.goToMyReports,
              child: const Text('Go to My Reports'),
            ),
          ],
        );
      case AddEvidenceStage.form:
        return _form();
    }
  }

  Widget _form() => TrackingBody(
    children: [
      if (c.request != null)
        TrackingCard(
          color: const Color(0xFFF7F9FB),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.reasonLine,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text('Deadline: ${c.deadlineLine}'),
              Text(
                (c.request as dynamic).description ??
                    (c.request as dynamic).informationNeeded ??
                    '',
              ),
            ],
          ),
        ),
      const SizedBox(height: 14),
      const Text(
        'Add supporting files',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      const Text('PNG, JPG/JPEG or PDF. Maximum 10 MB per file.'),
      TrackingCard(
        child: Column(
          children: [
            const Icon(Icons.upload_file, size: 32, color: Color(0xFF176B5B)),
            const Text(
              'File selection is ready to connect to the project file-picker service.',
            ),
            for (final f in c.files)
              ListTile(
                title: Text(f.file.name),
                subtitle: LinearProgressIndicator(value: f.progress),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => c.removeFile(f),
                ),
              ),
          ],
        ),
      ),
      if (c.fileErrors.isNotEmpty) ...[
        for (final e in c.fileErrors)
          Text(e, style: const TextStyle(color: Colors.red)),
        TextButton(
          onPressed: c.dismissFileErrors,
          child: const Text('Dismiss'),
        ),
      ],
      const SizedBox(height: 12),
      const Text(
        'Message (optional)',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      TextField(
        controller: c.note,
        maxLines: 5,
        maxLength: AddMoreEvidenceController.maxNoteLength,
        decoration: const InputDecoration(
          hintText: 'Write a response to the officer',
          border: OutlineInputBorder(),
        ),
      ),
      Align(alignment: Alignment.centerRight, child: Text(c.noteCountLabel)),
      Text(
        AddMoreEvidenceController.privacyNote,
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      if (c.submitFailed)
        Text(
          AddMoreEvidenceController.unableToSendMessage,
          style: const TextStyle(color: Colors.red),
        ),
      TrackingButton(
        label: c.isSubmitting ? 'Sending…' : 'Submit Evidence',
        enabled: c.canSubmit,
        onPressed: c.submit,
      ),
      TextButton(onPressed: c.cancel, child: const Text('Cancel')),
    ],
  );
}
