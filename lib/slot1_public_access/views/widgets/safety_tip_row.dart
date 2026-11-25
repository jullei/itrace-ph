import 'package:flutter/material.dart';

import '../../models/safety_tip.dart';
import 'info_row.dart';

/// White row showing one safety tip.
class SafetyTipRow extends StatelessWidget {
  const SafetyTipRow({super.key, required this.tip});

  final SafetyTip tip;

  @override
  Widget build(BuildContext context) {
    return InfoRow(
      title: tip.title,
      description: tip.description,
      iconPath: tip.iconPath,
      iconSize: tip.iconSize,
    );
  }
}
