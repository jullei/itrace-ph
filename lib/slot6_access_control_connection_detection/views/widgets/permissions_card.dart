import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/access_permission.dart';
import 'access_switch.dart';
import 'card_label.dart';

/// Figma 6.10's "Who can open this evidence".
///
/// Officers' switches change this screen only. Reporter and Admins are set
/// by role and cannot be changed. Nothing here enforces access.
class PermissionsCard extends StatelessWidget {
  const PermissionsCard({
    super.key,
    required this.permissions,
    required this.isOn,
    required this.onToggle,
  });

  final List<AccessPermission> permissions;
  final bool Function(AccessPermission permission) isOn;
  final ValueChanged<AccessPermission> onToggle;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardLabel('Who can open this evidence'),
          const SizedBox(height: PersonnelSizes.space4),
          for (int i = 0; i < permissions.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.softGrey),
            _PermissionRow(
              permission: permissions[i],
              isOn: isOn(permissions[i]),
              onToggle: () => onToggle(permissions[i]),
            ),
          ],
        ],
      ),
    );
  }
}

/// One person or role. The whole row is the switch, so it is easy to tap.
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.permission,
    required this.isOn,
    required this.onToggle,
  });

  final AccessPermission permission;
  final bool isOn;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final bool isFixed = permission.isFixed;
    final VoidCallback? onTap = isFixed ? null : onToggle;

    // Figma 5.13: "Fixed" beside a switch that the role sets. With very
    // large text there is no room beside the switch, so it goes under the
    // name, where every word still fits whole.
    final bool isFixedLabelBelow =
        isFixed && MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final Widget fixedLabel = Text(
      'Fixed',
      style: PersonnelTextStyles.meta.copyWith(color: AppColors.textMuted),
    );

    final Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          permission.name,
          style: PersonnelTextStyles.action.copyWith(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          permission.scope,
          style: PersonnelTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
        if (isFixedLabelBelow) fixedLabel,
      ],
    );

    return Semantics(
      container: true,
      toggled: isOn,
      enabled: !isFixed,
      label: '${permission.name}, ${permission.scope}',
      hint: isFixed ? 'Set by role' : null,
      // Kept here: excludeSemantics drops the InkWell's own tap action.
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: PersonnelSizes.space6,
            ),
            child: Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: PersonnelSizes.space12),
                if (isFixed && !isFixedLabelBelow) ...[
                  fixedLabel,
                  const SizedBox(width: PersonnelSizes.space8),
                ],
                AccessSwitch(isOn: isOn, isFixed: isFixed),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
