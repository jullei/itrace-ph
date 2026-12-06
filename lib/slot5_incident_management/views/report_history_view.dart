import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/error_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/report_history_controller.dart';
import '../models/report_action_models.dart';
import 'widgets/shadow_card.dart';

/// A report's status history, as the reporter's timeline shows it.
///
/// StatefulWidget: it loads from the backend, so loading and error change.
class ReportHistoryView extends StatefulWidget {
  const ReportHistoryView({super.key, required this.reference});

  final String reference;

  @override
  State<ReportHistoryView> createState() => _ReportHistoryViewState();
}

class _ReportHistoryViewState extends State<ReportHistoryView> {
  late final ReportHistoryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReportHistoryController(widget.reference)..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final String? error = _controller.errorMessage;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.personnelPadding,
                  ),
                  child: PersonnelTopBar(
                    title: 'History · ${widget.reference}',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                ),
                Expanded(
                  child: _controller.isLoading
                      ? const LoadingView()
                      : error != null
                      ? ErrorView(message: error, onRetry: _controller.load)
                      : _list(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list() {
    if (_controller.entries.isEmpty) {
      return const ErrorView(message: 'No history yet.');
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.personnelPadding,
        0,
        AppConstants.personnelPadding,
        16,
      ),
      child: PersonnelContentWidth(
        child: Column(
          spacing: 10,
          children: [
            for (final HistoryEntry e in _controller.entries.reversed)
              ShadowCard(
                padding: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      e.message,
                      style: AppTextStyles.itemTitle.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      '${e.dateLabel} · ${e.timeLabel}',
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
    );
  }
}
