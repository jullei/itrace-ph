import 'package:flutter/material.dart';

import '../../models/safety_tip.dart';
import 'info_row.dart';

/// One safety tip as a card.
class SafetyTipRow extends StatelessWidget {
  const SafetyTipRow({super.key, required this.tip});

  final SafetyTip tip;

  @override
  Widget build(BuildContext context) {
    return InfoRow(
      title: tip.title,
      description: tip.description,
      icon: tip.icon,
    );
  }
}
