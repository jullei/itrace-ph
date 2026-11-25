import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/evidence_file.dart';
import 'evidence_tile.dart';
import 'shadow_card.dart';

/// Card for one evidence file. Only "View" is tappable.
class EvidenceRow extends StatelessWidget {
  const EvidenceRow({super.key, required this.file, required this.onView});

  final EvidenceFile file;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: 12,
      child: Row(
        children: [
          SizedBox.square(
            dimension: 56,
            child: EvidenceTile(label: file.type, minHeight: 56),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: AppTextStyles.fileName.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  file.description,
                  style: AppTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _ViewButton(fileName: file.name, onTap: onView),
        ],
      ),
    );
  }
}

class _ViewButton extends StatelessWidget {
  const _ViewButton({required this.fileName, required this.onTap});

  final String fileName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      // Tells screen readers which file this opens.
      label: 'View $fileName',
      child: Material(
        color: AppColors.pureWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.coralRed, width: 1.5),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            // Figma padding 14 and 8 + border 1.5.
            padding: const EdgeInsets.symmetric(
              horizontal: 15.5,
              vertical: 9.5,
            ),
            child: ExcludeSemantics(
              child: Text(
                'View',
                style: AppTextStyles.actionLink.copyWith(
                  color: AppColors.burgundy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
