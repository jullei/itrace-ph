import 'package:flutter/material.dart';

import '../../../shared/widgets/demo_note.dart';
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
          const DemoNote(
            message: 'Demo only. Changes cannot be made or saved.',
          ),
        ],
      ),
    );
  }
}
