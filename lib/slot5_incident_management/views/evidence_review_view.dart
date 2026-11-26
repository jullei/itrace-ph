import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/evidence_review_controller.dart';
import '../models/report_details.dart';
import 'widgets/evidence_preview_sheet.dart';
import 'widgets/evidence_row.dart';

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
    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.reports,
        onSelect: _controller.openTab,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonnelTopBar(
                  title: 'Evidence Review',
                  onBack: _controller.goBack,
                  onHome: _controller.goHome,
                ),
                Column(
                  spacing: PersonnelSizes.listGap,
                  children: [
                    for (final file in _controller.files)
                      EvidenceRow(
                        file: file,
                        onView: () => _controller.openPreview(
                          () => EvidencePreviewSheet.show(context, file),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
