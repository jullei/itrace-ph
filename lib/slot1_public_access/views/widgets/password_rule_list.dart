import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_motion.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../utils/form_rules.dart';

/// The three password rules, each with a circle, a check or a cross that
/// changes as the user types. Grey while the password is empty.
class PasswordRuleList extends StatelessWidget {
  const PasswordRuleList({super.key, required this.password});

  final String password;

  static const List<(String, bool Function(String))> _rules = [
    ('At least 8 characters', FormRules.hasMinLength),
    ('At least one number', FormRules.hasNumber),
    ('At least one special character', FormRules.hasSpecial),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        for (final (label, check) in _rules) _rule(label, check(password)),
      ],
    );
  }

  Widget _rule(String label, bool isMet) {
    final (IconData icon, Color color) = password.isEmpty
        ? (Icons.radio_button_unchecked_rounded, AppColors.textMuted)
        : isMet
        ? (Icons.check_circle_rounded, AppColors.successGreen)
        : (Icons.cancel_rounded, AppColors.deepBurgundy);

    return Row(
      children: [
        AnimatedSwitcher(
          duration: AppMotion.fast,
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(icon, key: ValueKey<IconData>(icon), size: 16, color: color),
        ),
        const SizedBox(width: AppSpacing.xs - 2),
        Flexible(
          child: AnimatedDefaultTextStyle(
            duration: AppMotion.fast,
            style: AppType.caption.copyWith(color: color),
            child: Text(label),
          ),
        ),
      ],
    );
  }
}
