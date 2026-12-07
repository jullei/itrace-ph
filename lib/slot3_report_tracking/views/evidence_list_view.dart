import 'package:flutter/material.dart';
import '../controllers/evidence_list_controller.dart';
import 'tracking_view_widgets.dart';

class EvidenceListView extends StatefulWidget {
  const EvidenceListView({super.key, required this.reportId, this.clock});
  final String reportId;
  final DateTime Function()? clock;
  @override
  State<EvidenceListView> createState() => _EvidenceListViewState();
}

class _EvidenceListViewState extends State<EvidenceListView> {
  late final EvidenceListController c;
  @override
  void initState() {
    super.initState();
    c = EvidenceListController(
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
      title: 'Evidence List',
      subtitle: c.reference,
      onBack: c.goBack,
      child: _body(),
    ),
  );
  Widget _body() {
    if (c.data == null) {
      return c.hasLoadError
          ? TrackingStatePanel(
              title: 'Unable to load this report',
              message: EvidenceListController.unableToLoadMessage,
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
    }
    return TrackingBody(
      children: [
        Text(
          c.title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        const SizedBox(height: 14),
        // Two columns from 700 px up.
        TrackingResponsiveColumns(
          spacing: 8,
          children: [
            for (final item in c.items)
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(
                    (item as dynamic).fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(c.subtitle(item)),
                  trailing: (item as dynamic).addedAfterRequest == true
                      ? const TrackingTag('Added After Request')
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
