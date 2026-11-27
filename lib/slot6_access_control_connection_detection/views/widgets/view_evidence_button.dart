import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../slot5_incident_management/views/widgets/action_button.dart';

/// Figma 6.8's outlined button with a lock and a chevron.
///
/// Figma adds "encrypted" to the label. Nothing is encrypted, so the label
/// only gives the number of files.
class ViewEvidenceButton extends StatelessWidget {
  const ViewEvidenceButton({
    super.key,
    required this.filesLabel,
    required this.onTap,
  });

  /// For example "3 files".
  final String filesLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = 'View evidence · $filesLabel';
    final BorderRadius radius = BorderRadius.circular(
      PersonnelSizes.controlRadius,
    );

    return Semantics(
      button: true,
      label: label,
      // Kept here: excludeSemantics drops the InkWell's own tap action.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.burgundy, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Same height as ActionButton.
            constraints: BoxConstraints(
              minHeight: ActionButton.minHeightFor(ActionKind.secondary),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PersonnelSizes.space16,
                vertical: PersonnelSizes.space12,
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/icons/lock.png',
                    width: 16,
                    height: 16,
                    color: AppColors.burgundy,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: PersonnelSizes.space8),
                  Expanded(
                    child: Text(
                      label,
                      style: ActionButton.textStyle.copyWith(
                        color: AppColors.burgundy,
                      ),
                    ),
                  ),
                  const SizedBox(width: PersonnelSizes.space8),
                  Image.asset(
                    'assets/icons/chevron_right.png',
                    width: 16,
                    height: 16,
                    color: AppColors.burgundy,
                    excludeFromSemantics: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
