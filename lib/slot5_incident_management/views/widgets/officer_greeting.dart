import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/dashboard_summary.dart';

/// Avatar, greeting and notification bell.
class OfficerGreeting extends StatelessWidget {
  const OfficerGreeting({
    super.key,
    required this.officer,
    required this.onNotifications,
  });

  final Officer officer;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.blushPink,
              shape: BoxShape.circle,
            ),
            child: Text(
              officer.initials,
              // Keeps the initials inside the circle.
              textScaler: TextScaler.noScaling,
              style: AppTextStyles.avatar.copyWith(color: AppColors.burgundy),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good morning,',
                  style: AppTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  officer.name,
                  style: AppTextStyles.itemTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Notifications',
            child: InkResponse(
              onTap: onNotifications,
              radius: 20,
              child: SizedBox.square(
                dimension: 32,
                child: Center(
                  child: Image.asset(
                    'assets/icons/bell.png',
                    width: 20,
                    height: 20,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
