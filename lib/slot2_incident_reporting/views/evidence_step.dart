import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_text_styles.dart';
import '../controllers/report_flow_controller.dart';
import '../models/report_form_models.dart';
import 'widgets/flow_widgets.dart';

/// Step 2 of 3: "Do you have proof?" and Add Evidence (optional).
class EvidenceStep extends StatelessWidget {
  const EvidenceStep({super.key, required this.controller});

  final ReportFlowController controller;

  Future<void> _choosePhotoSource(BuildContext context) async {
    final String? choice = await showFlowSheet<String>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: AppColors.burgundy),
            title: const Text('Take a photo'),
            onTap: () => Navigator.of(context).pop('camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: AppColors.burgundy),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.of(context).pop('gallery'),
          ),
        ],
      ),
    );
    if (choice == 'camera') await controller.takePhoto();
    if (choice == 'gallery') await controller.choosePhotos();
  }

  @override
  Widget build(BuildContext context) {
    final ReportFlowController c = controller;
    final bool intro = !c.evidenceStarted && c.evidence.isEmpty;
    return intro ? _intro(context) : _list(context);
  }

  Widget _tiles(BuildContext context) => Row(
    children: [
      Expanded(
        child: DashedTile(
          icon: Icons.image_outlined,
          label: 'Photo',
          onTap: () => _choosePhotoSource(context),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: DashedTile(
          icon: Icons.insert_drive_file_outlined,
          label: 'PDF',
          onTap: controller.choosePdfs,
        ),
      ),
    ],
  );

  Widget _lock() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 2),
        child: Icon(Icons.lock_outline, size: 14, color: AppColors.textMuted),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          'Only Authorized Officers allowed to access this report can view your files.',
          style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
        ),
      ),
    ],
  );

  Widget _intro(BuildContext context) {
    Widget option(IconData icon, String title, String sub, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.paleBlush),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.paleBlush,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.burgundy, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.bodyStrong.copyWith(color: AppColors.textDark)),
                    Text(sub, style: AppTextStyles.small.copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Do you have proof?', style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
        const SizedBox(height: 4),
        Text(
          'Add screenshots, receipts or statements. PNG, JPG/JPEG or PDF, up to 10 MB each. Optional.',
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        option(Icons.image_outlined, 'Photo or screenshot', 'Chats, receipts, profiles', () => _choosePhotoSource(context)),
        option(Icons.description_outlined, 'File (PDF)', 'Statements, transaction records', controller.choosePdfs),
        _lock(),
      ],
    );
  }

  Widget _attachedCard(ReportFlowController c) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.pureWhite,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      border: Border.all(color: AppColors.paleBlush),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Attached (${c.evidence.length})',
            style: AppTextStyles.bodyStrong.copyWith(color: AppColors.textDark)),
        const SizedBox(height: AppSpacing.sm),
        if (c.evidence.isEmpty)
          Text('No files yet.', style: AppTextStyles.small.copyWith(color: AppColors.textMuted)),
        for (final EvidenceItem item in c.evidence) _FileRow(item: item, controller: c),
      ],
    ),
  );

  Widget _list(BuildContext context) {
    final ReportFlowController c = controller;
    final EvidenceNotice? n = c.notice;
    if (n != null) {
      // Problem state: banner, the list, and the accepted-files hint.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NoticeBanner(title: n.title, lines: n.lines),
          const SizedBox(height: AppSpacing.md),
          _attachedCard(c),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.info_outline, size: 16, color: AppColors.textMuted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Accepted: PNG, JPG/JPEG and PDF. Max 10 MB per file.',
                  style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tiles(context),
        const SizedBox(height: AppSpacing.md),
        _attachedCard(c),
        const SizedBox(height: AppSpacing.md),
        FormInput(
          label: 'Add a note',
          optional: true,
          controller: c.evidenceNote,
          hint: 'e.g. Payment was sent on Nov 21 at 8:15 PM.',
          maxLines: 3,
          maxLength: 500,
          showCounter: false,
        ),
        const SizedBox(height: AppSpacing.sm),
        _lock(),
      ],
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.item, required this.controller});

  final EvidenceItem item;
  final ReportFlowController controller;

  @override
  Widget build(BuildContext context) {
    final bool failed = item.state == EvidenceState.failed;
    final bool uploading = item.state == EvidenceState.uploading;
    final String status = switch (item.state) {
      EvidenceState.uploaded => '${item.sizeLabel} · Uploaded',
      EvidenceState.uploading => 'Uploading… ${(item.progress * 100).round()}%',
      EvidenceState.failed => 'Upload failed',
    };
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: failed ? const EdgeInsets.all(AppSpacing.xs) : const EdgeInsets.symmetric(vertical: 2),
      decoration: failed
          ? BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.burgundy),
            )
          : null,
      child: Row(
        children: [
          FileBadge(item.type),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(color: AppColors.textDark)),
                Text(status,
                    style: AppTextStyles.small.copyWith(
                      color: failed ? AppColors.deepBurgundy : AppColors.textMuted,
                      fontWeight: failed ? FontWeight.w600 : FontWeight.w400,
                    )),
                if (uploading)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: item.progress,
                        minHeight: 4,
                        color: AppColors.burgundy,
                        backgroundColor: AppColors.paleBlush,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (item.state == EvidenceState.uploaded) ...[
            const Icon(Icons.check, size: 16, color: AppColors.deepBurgundy),
            TextButton(
              onPressed: () => controller.removeFile(item),
              child: Text('Remove', style: AppTextStyles.small.copyWith(color: AppColors.deepBurgundy, decoration: TextDecoration.underline)),
            ),
          ] else if (uploading)
            TextButton(
              onPressed: () => controller.cancelUpload(item),
              child: Text('Cancel', style: AppTextStyles.small.copyWith(color: AppColors.deepBurgundy, decoration: TextDecoration.underline)),
            )
          else
            TextButton(
              onPressed: () => controller.retry(item),
              child: Text('Retry', style: AppTextStyles.small.copyWith(color: AppColors.deepBurgundy, decoration: TextDecoration.underline)),
            ),
        ],
      ),
    );
  }
}
