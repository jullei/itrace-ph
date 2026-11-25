import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/evidence_file.dart';
import 'evidence_tile.dart';
import 'personnel_button.dart';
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
          file.name,
          style: AppTextStyles.detailTitle.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 20),
        const EvidenceTile(label: 'Evidence preview', minHeight: 200),
        const SizedBox(height: 10),
        // Disabled: there is no file to download.
        const PersonnelButton.outlined(label: 'Download', onTap: null),
        const SizedBox(height: 8),
        PersonnelButton.outlined(
          label: 'Cancel',
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
