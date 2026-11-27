import 'package:flutter/material.dart';

import '../../../shared/constants/personnel_sizes.dart';
import '../../../slot5_incident_management/views/widgets/action_button.dart';

/// Two buttons side by side, as in Figma 6.2, or one under the other when a
/// label would not fit on one line. The order stays the same.
class DecisionButtons extends StatelessWidget {
  const DecisionButtons({super.key, required this.first, required this.second});

  final ActionButton first;
  final ActionButton second;

  static const double _gap = PersonnelSizes.space16;

  bool _fitsSideBySide(BuildContext context, double width) {
    final double room =
        (width - _gap) / 2 - 2 * (ActionButton.sidePadding + 1.5);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    for (final button in [first, second]) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: button.label, style: ActionButton.textStyle),
        textScaler: scaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final double labelWidth = painter.width;
      painter.dispose();
      if (labelWidth > room) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_fitsSideBySide(context, constraints.maxWidth)) {
          return Row(
            children: [
              Expanded(child: first),
              const SizedBox(width: _gap),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PersonnelSizes.space8,
          children: [first, second],
        );
      },
    );
  }
}
