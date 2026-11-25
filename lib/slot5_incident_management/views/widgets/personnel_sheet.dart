import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';

/// Frame shared by the bottom sheets in Slot 5.
class PersonnelSheet extends StatelessWidget {
  const PersonnelSheet({super.key, required this.children});

  final List<Widget> children;

  /// Opens [sheet]. Completes with the value it closes with, or null.
  static Future<T?> show<T>(BuildContext context, Widget sheet) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      elevation: 0,
      backgroundColor: AppColors.pureWhite,
      barrierColor: AppColors.textDark.withValues(alpha: 0.45),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Scrolls only if the screen is too short.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        18,
        16,
        22 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
