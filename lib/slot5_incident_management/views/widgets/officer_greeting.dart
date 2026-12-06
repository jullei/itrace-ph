import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/info_pill.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../models/dashboard_summary.dart';

/// Figma 5.1 header: avatar tile, greeting, notification bell with its
/// unread badge, and the chips "Authorized Officer" and the officer's city.
class OfficerGreeting extends StatelessWidget {
  const OfficerGreeting({
    super.key,
    required this.officer,
    required this.onNotifications,
    this.unreadCount = 0,
  });

  final Officer officer;
  final VoidCallback onNotifications;

  /// Shown in the red badge. No badge when 0.
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final String? city = officer.city;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.paleBlush,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  officer.initials,
                  // Keeps the initials inside the tile.
                  textScaler: TextScaler.noScaling,
                  style: AppTextStyles.avatar.copyWith(
                    fontSize: 16,
                    color: AppColors.burgundy,
                  ),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              _Bell(onTap: onNotifications, unreadCount: unreadCount),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              const InfoPill(label: 'Authorized Officer'),
              if (city != null) _CityChip(label: city),
            ],
          ),
        ],
      ),
    );
  }
}

/// Grey chip with the officer's city.
class _CityChip extends StatelessWidget {
  const _CityChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.2),
      decoration: const ShapeDecoration(
        color: AppColors.softGrey,
        shape: StadiumBorder(),
      ),
      child: Text(
        label,
        style: PersonnelTextStyles.pill.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell({required this.onTap, required this.unreadCount});

  final VoidCallback onTap;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: unreadCount == 0
          ? 'Notifications'
          : 'Notifications, $unreadCount unread',
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox.square(
          dimension: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/icons/bell.png',
                width: 22,
                height: 22,
                excludeFromSemantics: true,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: const ShapeDecoration(
                      color: AppColors.burgundy,
                      shape: StadiumBorder(),
                    ),
                    child: Text(
                      '$unreadCount',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.pureWhite,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
