import 'package:flutter/material.dart';

import '../controllers/report_action_form_controller.dart';
import '../services/slot5_json.dart';
import '../services/report_action_source.dart';
import 'widgets/action_text_box.dart';
import 'widgets/action_form_frame.dart';

/// Request Additional Information. The reporter gets 3 days to respond.
///
/// StatefulWidget: the typed message and the sending/error state change.
/// Nothing is said to be sent until the server confirmed.
class RequestInformationView extends StatefulWidget {
  const RequestInformationView({
    super.key,
    required this.reference,
    this.source = reportActionSource,
  });

  final String reference;

  /// Where the action goes. The backend source when switched on.
  final ReportActionSource source;

  @override
  State<RequestInformationView> createState() => _RequestInformationViewState();
}

class _RequestInformationViewState extends State<RequestInformationView> {
  static const int _maxLength = 500;

  late final ReportActionFormController _controller =
      ReportActionFormController(source: widget.source);
  final TextEditingController _message = TextEditingController();
  String? _fieldError;

  @override
  void dispose() {
    _controller.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    final String text = _message.text.trim();
    if (text.isEmpty) {
      setState(() => _fieldError = 'Write what information you need.');
      return;
    }
    setState(() => _fieldError = null);
    _controller.submit((source) => source.requestInfo(widget.reference, text));
  }

  String _successMessage() {
    final DateTime? due = _controller.outcome?.dueAt;
    final String until = due == null
        ? 'within 3 days'
        : 'until ${Slot5Json.dateLabel(due.toUtc().toIso8601String())}';
    return '${widget.reference} is now Needs More Information. The reporter '
        'has $until to respond.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => ActionFormFrame(
        title: 'Request information',
        controller: _controller,
        submitLabel: 'Send request',
        sendingLabel: 'Sending…',
        onSubmit: _submit,
        successTitle: 'Request recorded',
        successMessage: _successMessage,
        form: ActionTextBox(
          label: 'What information do you need? (required)',
          hint: 'For example: please send the payment receipt.',
          controller: _message,
          maxLength: _maxLength,
          enabled: !_controller.isLoading,
          errorText: _fieldError,
          onChanged: (_) {
            if (_fieldError != null) setState(() => _fieldError = null);
          },
        ),
      ),
    );
  }
}
