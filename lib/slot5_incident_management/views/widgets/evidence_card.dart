import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/evidence_file.dart';
import 'hifi_colors.dart';
import 'shadow_card.dart';

/// Figma 5.3 evidence card: "EVIDENCE (n)", the links "Manage Access" and
/// "Review All", and 75 x 40 thumbnails. A PDF shows a tint tile with "PDF".
///
/// Without [onManageAccess] only "Review All" shows, as on the read-only
/// Record Details (Figma 5.20).
class EvidenceCard extends StatelessWidget {
  const EvidenceCard({
    super.key,
    required this.count,
    required this.files,
    required this.onReviewAll,
    this.onManageAccess,
  });

  /// Shown in the heading. The number of files the report has.
  final int count;

  /// The files to draw thumbnails for.
  final List<EvidenceFile> files;

  /// Null on a read-only page: no "Manage Access" link.
  final VoidCallback? onManageAccess;
  final VoidCallback onReviewAll;

  static const double thumbnailWidth = 75;
  static const double thumbnailHeight = 40;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onManageAccess = this.onManageAccess;
    final TextStyle link = AppTextStyles.actionLink.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppColors.burgundy,
    );

    return ShadowCard(
      padding: 12,
      radius: 16,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'EVIDENCE ($count)',
                style: AppTextStyles.meta.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              Wrap(
                spacing: 16,
                children: [
                  if (onManageAccess != null)
                    _Link(
                      label: 'Manage Access',
                      style: link,
                      onTap: onManageAccess,
                    ),
                  _Link(label: 'Review All', style: link, onTap: onReviewAll),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (files.isEmpty)
            Text(
              'No files attached.',
              style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final EvidenceFile f in files) _Thumbnail(file: f),
              ],
            ),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.label, required this.style, required this.onTap});

  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkResponse(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(widthFactor: 1, child: Text(label, style: style)),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.file});

  final EvidenceFile file;

  @override
  Widget build(BuildContext context) {
    final bool isPdf = file.type.toUpperCase() == 'PDF';
    return Semantics(
      label: '${file.type} file ${file.name}',
      excludeSemantics: true,
      child: Container(
        width: EvidenceCard.thumbnailWidth,
        height: EvidenceCard.thumbnailHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPdf ? AppColors.paleBlush : HifiColors.thumbnail,
          borderRadius: BorderRadius.circular(8),
        ),
        child: isPdf
            ? Text(
                'PDF',
                textScaler: TextScaler.noScaling,
                style: AppTextStyles.navLabel.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepBurgundy,
                ),
              )
            : null,
      ),
    );
  }
}
