import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/utils/ph_mobile_spacing_formatter.dart';
import '../../shared/utils/ph_phone.dart';
import '../controllers/report_flow_controller.dart';
import '../models/report_form_models.dart';
import 'widgets/date_time_sheet.dart';
import 'widgets/flow_widgets.dart';

/// Step 1 of 3: What happened? (Figma Slot 2, Incident details.)
class DetailsStep extends StatelessWidget {
  const DetailsStep({super.key, required this.controller});

  final ReportFlowController controller;

  /// One sheet for the calendar and the time. The box shows the result the
  /// same way as before: "Nov 21, 2026 · 8:15 PM".
  Future<void> _pickDateTime(BuildContext context) async {
    final DateTime? picked = await showIncidentDateTimeSheet(
      context,
      initial: controller.incidentAt,
    );
    if (picked == null) return;
    controller.update(() => controller.incidentAt = picked);
    controller.clearError('incidentAt');
  }

  @override
  Widget build(BuildContext context) {
    final ReportFlowController c = controller;
    final ReportFormMeta meta = c.meta!;
    final Map<String, String> err = c.fieldErrors;
    const SizedBox gap = SizedBox(height: AppSpacing.md);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (c.showMissingBanner) ...[
          NoticeBanner(
            title: 'Some required details are missing',
            lines: [
              'Fill in the ${err.length} ${err.length == 1 ? 'field' : 'fields'} marked below to continue.',
            ],
          ),
          gap,
        ],
        Text('What happened?', style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
        const SizedBox(height: 4),
        Text(
          'Tell us the basics. You can add proof on the next step.',
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        gap,
        const FieldLabel('Incident type', required: true),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final IncidentCategory cat in meta.categories)
              _TypeChip(
                label: cat.name,
                selected: c.categoryId == cat.id,
                hasError: err.containsKey('categoryId'),
                onTap: () {
                  c.update(() => c.categoryId = cat.id);
                  c.clearError('categoryId');
                },
              ),
          ],
        ),
        FieldError(err['categoryId']),
        if (c.isOtherCategory) ...[
          gap,
          FormInput(
            label: 'Specify the incident type',
            required: true,
            controller: c.categoryOther,
            hint: 'Type the incident type',
            maxLength: 100,
            error: err['categoryOther'],
            onChanged: () => c.clearError('categoryOther'),
          ),
        ],
        gap,
        const FieldLabel('Date and time', required: true),
        Semantics(
          button: true,
          label: 'Date and time',
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.md),
            onTap: () => _pickDateTime(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: err.containsKey('incidentAt') ? AppColors.burgundy : AppColors.paleBlush,
                  width: 1.266,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.incidentAt == null
                          ? 'Select date and time'
                          : ReportDates.dateTime(c.incidentAt!),
                      style: AppTextStyles.input.copyWith(
                        color: c.incidentAt == null ? AppColors.textMuted : AppColors.textDark,
                      ),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ),
        FieldError(err['incidentAt']),
        gap,
        FormInput(
          label: 'Description',
          required: true,
          controller: c.description,
          hint: 'Describe what happened, who was involved and what was lost.',
          maxLines: 5,
          maxLength: ReportFlowController.descriptionMax,
          error: err['description'],
          helper: 'Never include passwords or OTPs.',
          onChanged: () => c.clearError('description'),
        ),
        gap,
        FormSelect<int>(
          label: 'City (within NCR)',
          required: true,
          hint: 'Select city or municipality',
          items: {for (final CityOption o in meta.cities) o.id: o.name},
          value: c.cityId,
          error: err['cityId'],
          onChanged: (v) {
            c.update(() => c.cityId = v);
            c.clearError('cityId');
          },
        ),
        gap,
        FormSelect<String>(
          label: 'Platform',
          optional: true,
          hint: 'Select platform',
          items: {for (final String p in meta.platforms) p: p},
          value: c.platform,
          onChanged: (v) => c.update(() => c.platform = v),
        ),
        if (c.isOtherPlatform) ...[
          gap,
          FormInput(
            label: 'Please specify',
            controller: c.platformOther,
            hint: 'Please specify',
            maxLength: 100,
            error: err['platformOther'],
            onChanged: () => c.clearError('platformOther'),
          ),
        ],
        gap,
        FormInput(
          label: 'Scammer contact no.',
          optional: true,
          controller: c.contact,
          hint: 'e.g. 0917 000 0000',
          keyboardType: TextInputType.phone,
          helper: 'Adding a contact number helps find related reports.',
          error: err['suspectContact'],
          // Only what a phone number can hold: digits, +, -, spaces, brackets.
          // A mobile number gets its spaces while it is typed: 0917 000 0000.
          formatters: [
            FilteringTextInputFormatter.allow(PhPhone.allowedCharacters),
            PhMobileSpacingFormatter(),
            LengthLimitingTextInputFormatter(PhPhone.maxTypedLength),
          ],
          onChanged: () => c.clearError('suspectContact'),
        ),
        gap,
        FormSelect<String>(
          label: 'E-wallet',
          optional: true,
          hint: 'Select e-wallet',
          items: {for (final String w in meta.ewallets) w: w},
          value: c.ewallet,
          onChanged: (v) => c.update(() => c.ewallet = v),
        ),
        if (c.isOtherEwallet) ...[
          gap,
          FormInput(
            label: 'Specify the e-wallet',
            required: true,
            controller: c.ewalletOther,
            hint: 'Name of e-wallet',
            maxLength: 50,
            error: err['ewalletOther'],
            onChanged: () => c.clearError('ewalletOther'),
          ),
        ],
        gap,
        FormInput(
          label: 'Suspect name',
          optional: true,
          controller: c.suspectName,
          hint: 'e.g. name used by the scammer',
          maxLength: 100,
        ),
        gap,
        FormInput(
          label: 'Suspect link',
          optional: true,
          controller: c.suspectLink,
          hint: 'Paste a profile or page link',
          keyboardType: TextInputType.url,
          maxLength: 300,
        ),
        gap,
        FormInput(
          label: 'Amount lost (₱)',
          optional: true,
          controller: c.amount,
          hint: '₱ 0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: err['amountLost'],
          // Digits, a decimal point and thousands commas only.
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,₱ ]'))],
          onChanged: () => c.clearError('amountLost'),
        ),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.selected, required this.hasError, required this.onTap});

  final String label;
  final bool selected;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.paleBlush : AppColors.pureWhite,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: selected || hasError ? AppColors.burgundy : AppColors.paleBlush,
              width: 1.266,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check, size: 14, color: AppColors.burgundy),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: AppTextStyles.small.copyWith(
                  color: selected ? AppColors.burgundy : AppColors.textDark,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
