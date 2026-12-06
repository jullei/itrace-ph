import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/widgets/whole_words_text.dart';
import '../../models/personnel_account.dart';
import 'shadow_card.dart';

/// Figma 5.16's account card: avatar, name, email, role pill, then assigned role, city and case.
class PersonnelAccountCard extends StatelessWidget {
  const PersonnelAccountCard({super.key, required this.account});

  final PersonnelAccount account;

  static const double _avatar = 48;

  @override
  Widget build(BuildContext context) {
    final String? caseNumber = account.assignedCaseNumber;
    // With very large text there is no room for the pill beside the
    // avatar, so it goes under the row, where its words fit whole.
    final bool isPillBelow = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final Widget pill = InfoPill(label: account.role.label);

    return ShadowCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: _avatar,
                  height: _avatar,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.blushPink,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    account.initials,
                    // Keeps the initials inside the circle.
                    textScaler: TextScaler.noScaling,
                    style: AppTextStyles.detailTitle.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(
                      account.name,
                      style: AppTextStyles.detailTitle.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    // An email has no spaces, so it is scaled, never broken.
                    WholeWordsText(
                      account.email,
                      style: AppTextStyles.meta.copyWith(
                        color: AppColors.restrictedText,
                      ),
                    ),
                    if (!isPillBelow) pill,
                  ],
                ),
              ),
            ],
          ),
          if (isPillBelow) Align(alignment: Alignment.centerLeft, child: pill),
          const Divider(height: 1, thickness: 1, color: AppColors.softGrey),
          _InfoRow(label: 'Assigned role', value: account.role.label),
          _InfoRow(label: 'City', value: account.city),
          if (caseNumber != null)
            _InfoRow(label: 'Assigned case', value: caseNumber),
        ],
      ),
    );
  }
}

/// A label on the left and its value on the right. They stack when there
/// is no room beside each other.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(
            label,
            style: AppTextStyles.fileName.copyWith(
              fontWeight: FontWeight.w400,
              color: AppColors.restrictedText,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.fileName.copyWith(color: AppColors.textDark),
          ),
        ],
      ),
    );
  }
}
