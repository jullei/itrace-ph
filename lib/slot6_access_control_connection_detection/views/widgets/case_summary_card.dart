import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/incident_case.dart';

/// The case's title, status, number and assigned officers (Figma 6.6).
class CaseSummaryCard extends StatelessWidget {
  const CaseSummaryCard({super.key, required this.incidentCase});

  final IncidentCase incidentCase;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap moves the status to a new line if it does not fit.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PersonnelSizes.space8,
            runSpacing: PersonnelSizes.space4,
            children: [
              Text(
                incidentCase.title,
                style: PersonnelTextStyles.barTitle.copyWith(
                  color: AppColors.textDark,
                ),
              ),
              // Same colors as Figma's "Open" pill.
              InfoPill(label: incidentCase.statusLabel),
            ],
          ),
          const SizedBox(height: PersonnelSizes.space4),
          Text(
            '${incidentCase.caseNumber} · '
            'Assigned: ${incidentCase.assignedOfficers.join(', ')}',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
