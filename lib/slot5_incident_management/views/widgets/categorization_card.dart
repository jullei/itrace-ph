import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/incident_details.dart';
import '../../models/incident_record.dart';
import 'labelled_box.dart';
import 'shadow_card.dart';
import 'small_button.dart';

/// Category, subcategory and tags. Read-only.
class CategorizationCard extends StatelessWidget {
  const CategorizationCard({
    super.key,
    required this.record,
    required this.details,
  });

  final IncidentRecord record;
  final IncidentDetails details;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: 12,
      verticalPadding: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          LabelledBox(
            label: 'Category',
            value: record.report.category,
            isSelect: true,
          ),
          LabelledBox(label: 'Subcategory', value: details.subcategory),
          LabelledBox(label: 'Tags', value: details.tags),
          const Align(
            alignment: Alignment.centerLeft,
            // Disabled: nothing can be saved.
            child: SmallButton(label: 'Save categorization', onTap: null),
          ),
          const _DemoNote(),
        ],
      ),
    );
  }
}

/// Says that nothing can be changed. Not part of the Figma design.
class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border.all(color: AppColors.warningText),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        'Demo only. Changes cannot be made or saved.',
        textAlign: TextAlign.center,
        style: AppTextStyles.meta.copyWith(
          color: AppColors.warningText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
