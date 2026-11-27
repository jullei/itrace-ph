import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';

/// Figma 6.10's switch: 40 × 22, Burgundy when on, with a white knob.
///
/// A fixed switch is drawn at 55 % and cannot be changed. This widget only
/// draws; its row handles taps and what screen readers hear.
class AccessSwitch extends StatelessWidget {
  const AccessSwitch({super.key, required this.isOn, required this.isFixed});

  final bool isOn;
  final bool isFixed;

  static const double width = 40;
  static const double height = 22;
  static const double _knob = 18;

  @override
  Widget build(BuildContext context) {
    final Color track = isOn
        ? AppColors.burgundy.withValues(alpha: isFixed ? 0.55 : 1)
        : AppColors.warmGrey;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      height: height,
      padding: const EdgeInsets.all((height - _knob) / 2),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 150),
        alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: _knob,
          height: _knob,
          decoration: const BoxDecoration(
            color: AppColors.pureWhite,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
