import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/utils/ph_phone.dart';
import '../controllers/report_flow_controller.dart';
import '../models/report_form_models.dart';
import 'widgets/flow_widgets.dart';

/// Step 3 of 3: Review your report. Edit links go back to the step.
class ReviewStep extends StatelessWidget {
  const ReviewStep({super.key, required this.controller});

  final ReportFlowController controller;

  @override
  Widget build(BuildContext context) {
    final ReportFlowController c = controller;
    final List<(String, String)> rows = [
      ('Type', c.categoryLabel),
      ('Date and time', c.incidentAt == null ? '' : ReportDates.dateTime(c.incidentAt!)),
      ('City (within NCR)', c.city?.name ?? ''),
      ('Description', c.description.text.trim()),
      ('Platform', c.platformLabel),
      // Shown the way it will be saved.
      ('Scammer contact no.', PhPhone.format(PhPhone.normalize(c.contact.text) ?? c.contact.text)),
      ('E-wallet', c.ewalletLabel),
      ('Suspect name', c.suspectName.text.trim()),
      ('Suspect link', c.suspectLink.text.trim()),
      ('Amount lost (₱)', c.amount.text.trim().isEmpty ? '' : '₱${c.amount.text.replaceAll('₱', '').trim()}'),
    ];
    final List<EvidenceItem> files = c.evidence.where((e) => e.state == EvidenceState.uploaded).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Review your report', style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
        const SizedBox(height: 4),
        Text(
          'Check the details below. You can still make changes.',
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        _Card(
          title: 'Incident details',
          onEdit: () => c.goTo(ReportStep.details),
          children: [
            for (final (String label, String value) in rows)
              if (value.isNotEmpty) _Row(label: label, value: value, bold: label != 'Description'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _Card(
          title: 'Evidence (${files.length})',
          onEdit: () => c.goTo(ReportStep.evidence),
          children: [
            if (files.isEmpty)
              Text('No files attached.', style: AppTextStyles.small.copyWith(color: AppColors.textMuted)),
            for (final EvidenceItem f in files)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    FileBadge(f.type),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(f.name,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyStrong.copyWith(color: AppColors.textDark)),
                    ),
                    Text(f.sizeLabel, style: AppTextStyles.small.copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
            if (c.evidenceNote.text.trim().isNotEmpty) _Row(label: 'Note', value: c.evidenceNote.text.trim(), bold: false),
          ],
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.onEdit, required this.children});

  final String title;
  final VoidCallback onEdit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.paleBlush),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTextStyles.cardTitle.copyWith(color: AppColors.textDark))),
              Semantics(
                button: true,
                label: 'Edit $title',
                child: InkWell(
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      'Edit',
                      style: AppTextStyles.link.copyWith(
                        color: AppColors.deepBurgundy,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ...children,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.bold = true});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.small.copyWith(color: AppColors.textMuted)),
          Text(
            value,
            style: AppTextStyles.body.copyWith(
              color: AppColors.textDark,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
