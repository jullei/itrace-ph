import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/evidence_file.dart';
import 'evidence_tile.dart';
import '../../../shared/widgets/demo_note.dart';
import 'action_button.dart';
import 'evidence_row.dart';
import 'personnel_sheet.dart';

/// Figma "Modal · Evidence preview".
///
/// It shows Figma's placeholder text, because there are no real files.
/// Opening it is NOT LOGGED. See EvidenceReviewController.
class EvidencePreviewSheet extends StatelessWidget {
  const EvidencePreviewSheet({super.key, required this.file});

  final EvidenceFile file;

  /// Opens the sheet. Completes when it closes.
  static Future<void> show(BuildContext context, EvidenceFile file) =>
      PersonnelSheet.show<void>(context, EvidencePreviewSheet(file: file));

  @override
  Widget build(BuildContext context) {
    return PersonnelSheet(
      children: [
        Text(
          fileNameWithBreaks(file.name),
          style: AppTextStyles.detailTitle.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 20),
        const EvidenceTile(label: 'Evidence preview', minHeight: 200),
        const SizedBox(height: 10),
        // Disabled: there is no file to download.
        const ActionButton(label: 'Download', onTap: null),
        const SizedBox(height: 8),
        const DemoNote(message: 'Demo only. Files cannot be downloaded.'),
        const SizedBox(height: 8),
        ActionButton(label: 'Cancel', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
