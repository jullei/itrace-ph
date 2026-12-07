import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/role_permission.dart';
import 'shadow_card.dart';

/// Figma 5.12's "My Access": what the role allows, then what it restricts.
///
/// Read-only. Which permissions appear, and in which group, comes from the
/// data: nothing here decides it.
///
/// [isSideBySide], for wide pages: allowed on the left, restricted on the
/// right.
class MyAccessCard extends StatelessWidget {
  const MyAccessCard({
    super.key,
    required this.allowed,
    required this.restricted,
    this.isSideBySide = false,
  });

  final List<RolePermission> allowed;
  final List<RolePermission> restricted;
  final bool isSideBySide;

  @override
  Widget build(BuildContext context) {
    final List<Widget> allowedGroup = [
      const _GroupLabel('Allowed for your role', AppColors.allowedText),
      for (final permission in allowed) _PermissionRow(permission: permission),
    ];
    final List<Widget> restrictedGroup = [
      const _GroupLabel('Restricted for your role', AppColors.restrictedText),
      for (final permission in restricted)
        _PermissionRow(permission: permission),
    ];
    Widget group(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: children,
    );

    if (isSideBySide && allowed.isNotEmpty && restricted.isNotEmpty) {
      return ShadowCard(
        padding: 16,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            Expanded(child: group(allowedGroup)),
            Expanded(child: group(restrictedGroup)),
          ],
        ),
      );
    }

    return ShadowCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (allowed.isNotEmpty) ...allowedGroup,
          if (allowed.isNotEmpty && restricted.isNotEmpty)
            const SizedBox(height: 8),
          if (restricted.isNotEmpty) ...restrictedGroup,
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: text,
      excludeSemantics: true,
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.meta.copyWith(
          fontWeight: FontWeight.w600,
          height: 15 / 12,
          color: color,
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({required this.permission});

  final RolePermission permission;

  static const double _badge = 22;

  @override
  Widget build(BuildContext context) {
    final bool isAllowed = permission.isAllowed;

    return Semantics(
      label: '${isAllowed ? 'Allowed' : 'Restricted'}: ${permission.label}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              width: _badge,
              height: _badge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isAllowed ? AppColors.allowedTint : AppColors.softGrey,
                shape: BoxShape.circle,
              ),
              // Figma's icon/check and icon/lock.
              child: Image.asset(
                isAllowed
                    ? 'assets/icons/check_white.png'
                    : 'assets/icons/lock.png',
                width: isAllowed ? 13 : 12,
                height: isAllowed ? 13 : 12,
                fit: BoxFit.contain,
                color: isAllowed
                    ? AppColors.allowedText
                    : AppColors.restrictedText,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                permission.label,
                style: AppTextStyles.description.copyWith(
                  height: 16 / 13,
                  color: isAllowed
                      ? AppColors.textDark
                      : AppColors.restrictedText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
