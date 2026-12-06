import 'package:flutter/widgets.dart';

/// One public safety tip.
class SafetyTip {
  const SafetyTip({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}
