import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/evidence_review_controller.dart';
import '../models/report_details.dart';
import 'widgets/evidence_preview_sheet.dart';
import 'widgets/evidence_row.dart';
import 'widgets/hifi_colors.dart';
import 'widgets/shadow_card.dart';

/// Figma 5.4 Evidence Review. Shows static sample data.
class EvidenceReviewView extends StatefulWidget {
  const EvidenceReviewView({super.key, required this.details});

  final ReportDetails details;

  @override
  State<EvidenceReviewView> createState() => _EvidenceReviewViewState();
}

class _EvidenceReviewViewState extends State<EvidenceReviewView> {
  late final EvidenceReviewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = EvidenceReviewController(
      Navigator.of(context),
      widget.details,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.reports,
      // The highlighted Reports tab goes back to the list of reports.
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            PersonnelContentWidth.topPaddingOf(context, phone: 8),
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            wide: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonnelTopBar(
                  title: 'Evidence Review',
                  onBack: _controller.goBack,
                  onHome: _controller.goHome,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _controller.subtitle,
                    style: AppTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                _sideBySide(
                  // One white card holds every file row.
                  ShadowCard(
                    padding: 0,
                    verticalPadding: PersonnelSizes.space4,
                    radius: 16,
                    border: const BorderSide(color: AppColors.softGrey),
                    child: Column(
                      children: [
                        for (int i = 0; i < _controller.files.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.softGrey,
                            ),
                          EvidenceRow(
                            file: _controller.files[i],
                            onView: () => _controller.openPreview(
                              () => EvidencePreviewSheet.show(
                                context,
                                _controller.files[i],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const _FormatsNote(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Phones: the note under the files, as in Figma. Wider pages: beside them.
  Widget _sideBySide(Widget files, Widget note) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 840) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            files,
            const SizedBox(height: PersonnelSizes.space12),
            note,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: PersonnelSizes.space24,
        children: [
          Expanded(flex: 3, child: files),
          Expanded(flex: 2, child: note),
        ],
      );
    },
  );
}

/// Grey note under the list (hi-fi 5.4).
class _FormatsNote extends StatelessWidget {
  const _FormatsNote();

  static const String text =
      'Accepted formats: PNG, JPG/JPEG, PDF · max 10 MB per file. Officers '
      'can view and download but cannot edit or delete evidence.';

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HifiColors.noteBox,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}
