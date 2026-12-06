import 'package:flutter/material.dart';

import '../controllers/report_action_form_controller.dart';
import '../services/report_action_source.dart';
import 'widgets/action_form_frame.dart';
import 'widgets/action_text_box.dart';

/// Resolve a Verified report, with an optional outcome message.
///
/// StatefulWidget: the typed message and the sending/error state change.
class ResolveReportView extends StatefulWidget {
  const ResolveReportView({
    super.key,
    required this.reference,
    this.source = reportActionSource,
  });

  final String reference;

  /// Where the action goes. The backend source when switched on.
  final ReportActionSource source;

  /// What the reporter sees when no message is written.
  static const String standardMessage =
      'Your report was reviewed and handled by iTracePH.';

  @override
  State<ResolveReportView> createState() => _ResolveReportViewState();
}

class _ResolveReportViewState extends State<ResolveReportView> {
  late final ReportActionFormController _controller =
      ReportActionFormController(source: widget.source);
  final TextEditingController _message = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    final String text = _message.text.trim();
    _controller.submit(
      (ReportActionSource source) => source.resolve(
        widget.reference,
        outcomeMessage: text.isEmpty ? null : text,
      ),
    );
  }

  String _successMessage() {
    final String shown =
        _controller.outcome?.outcomeMessage ??
        ResolveReportView.standardMessage;
    return '${widget.reference} is now Resolved. The reporter will see: '
        '“$shown”';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => ActionFormFrame(
        title: 'Resolve report',
        controller: _controller,
        submitLabel: 'Resolve report',
        sendingLabel: 'Resolving…',
        onSubmit: _submit,
        successTitle: 'Report resolved',
        successMessage: _successMessage,
        form: ActionTextBox(
          label: 'Outcome message (optional)',
          hint:
              'If you leave this empty, the reporter sees: '
              '“${ResolveReportView.standardMessage}”',
          controller: _message,
          maxLength: 1000,
          enabled: !_controller.isLoading,
        ),
      ),
    );
  }
}
