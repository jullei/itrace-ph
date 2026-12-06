import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/loading_view.dart';
import '../controllers/report_action_form_controller.dart';
import '../models/report_action_models.dart';
import '../services/report_action_source.dart';
import 'widgets/action_error_banner.dart';
import 'widgets/action_form_frame.dart';
import 'widgets/action_text_box.dart';

/// Reject a report: one of the 6 reasons (loaded from the backend) and an
/// explanation.
///
/// StatefulWidget: the chosen reason, the typed text and the loading/error
/// state change.
class RejectReportView extends StatefulWidget {
  const RejectReportView({
    super.key,
    required this.reference,
    this.source = reportActionSource,
  });

  final String reference;

  /// Where the action goes. The backend source when switched on.
  final ReportActionSource source;

  @override
  State<RejectReportView> createState() => _RejectReportViewState();
}

class _RejectReportViewState extends State<RejectReportView> {
  late final ReportActionFormController _controller =
      ReportActionFormController(source: widget.source);
  final TextEditingController _explanation = TextEditingController();
  int? _reasonId;
  String? _fieldError;

  @override
  void initState() {
    super.initState();
    _controller.loadReasons();
  }

  @override
  void dispose() {
    _controller.dispose();
    _explanation.dispose();
    super.dispose();
  }

  void _submit() {
    final String text = _explanation.text.trim();
    final int? reasonId = _reasonId;
    if (reasonId == null) {
      setState(() => _fieldError = 'Choose a reason.');
      return;
    }
    if (text.isEmpty) {
      setState(() => _fieldError = 'Explain the reason.');
      return;
    }
    setState(() => _fieldError = null);
    _controller.submit(
      (source) => source.reject(widget.reference, reasonId, text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final bool noReasons = _controller.reasons.isEmpty;
        // Before the reasons are here there is nothing to choose.
        if (noReasons && !_controller.succeeded) {
          return Scaffold(
            body: SafeArea(
              child: _controller.isLoading
                  ? const LoadingView()
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ActionErrorBanner(
                            message:
                                _controller.errorMessage ??
                                'The reasons could not be loaded.',
                          ),
                          TextButton(
                            onPressed: _controller.loadReasons,
                            child: const Text('Try again'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('Back'),
                          ),
                        ],
                      ),
                    ),
            ),
          );
        }
        return ActionFormFrame(
          title: 'Reject report',
          controller: _controller,
          submitLabel: 'Reject report',
          sendingLabel: 'Rejecting…',
          isDestructive: true,
          onSubmit: _submit,
          successTitle: 'Report rejected',
          successMessage: () =>
              '${widget.reference} is now Rejected, and the reason was recorded.',
          form: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reason (required)',
                style: AppTextStyles.smallStrong.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              for (final RejectionReason reason in _controller.reasons)
                _ReasonRow(
                  reason: reason,
                  isSelected: reason.id == _reasonId,
                  onTap: _controller.isLoading
                      ? null
                      : () => setState(() {
                          _reasonId = reason.id;
                          _fieldError = null;
                        }),
                ),
              const SizedBox(height: 8),
              ActionTextBox(
                label: 'Explanation (required)',
                controller: _explanation,
                maxLength: 1000,
                enabled: !_controller.isLoading,
                errorText: _fieldError,
                onChanged: (_) {
                  if (_fieldError != null) setState(() => _fieldError = null);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({
    required this.reason,
    required this.isSelected,
    required this.onTap,
  });

  final RejectionReason reason;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.paleBlush : AppColors.pureWhite,
            border: Border.all(
              color: isSelected ? AppColors.burgundy : AppColors.softGrey,
              width: 1.266,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isSelected ? AppColors.burgundy : AppColors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reason.name,
                      style: AppTextStyles.itemTitle.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      reason.description,
                      style: AppTextStyles.meta.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
