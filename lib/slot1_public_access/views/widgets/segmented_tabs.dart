import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_motion.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';

/// A grey bar of equal tabs with a white thumb that slides to the selected
/// one (Figma "Segmented Control" on Explore and Guide).
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final List<T> values;
  final String Function(T value) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final int count = values.length;
    final int index = values.indexOf(selected);
    final double x = count < 2 ? 0 : -1 + 2 * index / (count - 1);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: AppColors.softGrey,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: AppMotion.medium,
              curve: AppMotion.curve,
              alignment: Alignment(x, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.pureWhite,
                    borderRadius: BorderRadius.circular(AppRadii.sm + 1),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                for (final value in values)
                  Expanded(child: _segment(value, value == selected)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment(T value, bool isSelected) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm + 1),
        onTap: isSelected
            ? null
            : () {
                HapticFeedback.selectionClick();
                onSelected(value);
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxs,
                vertical: AppSpacing.xs - 2,
              ),
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppType.label.copyWith(
                  color: isSelected ? AppColors.burgundy : AppColors.textMuted,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
                child: Text(labelOf(value), textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
