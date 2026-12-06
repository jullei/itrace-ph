import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/report_details.dart';
import 'shadow_card.dart';

/// Figma 5.3 "Reporting user" card: the label, an avatar with the person's
/// initials, the name, a Verified Email pill, the contact line, and the
/// confidentiality note.
class ReporterCard extends StatelessWidget {
  const ReporterCard({
    super.key,
    required this.name,
    required this.details,
    this.officerCity,
  });

  final String name;
  final ReportDetails details;

  /// The viewing officer's city, for the note. Falls back to the report's
  /// city, then to a general wording.
  final String? officerCity;

  String get _initials {
    final List<String> words = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    return words.length == 1
        ? words.first[0]
        : '${words.first[0]}${words.last[0]}';
  }

  String get _note {
    final String? city = officerCity ?? details.city;
    return city == null
        ? 'Confidential · visible to officers of this city only.'
        : 'Confidential · visible to $city officers only.';
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle small = AppTextStyles.meta.copyWith(
      fontSize: 11,
      height: 14 / 11,
      color: AppColors.textMuted,
    );

    return ShadowCard(
      padding: 12,
      radius: 16,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'REPORTING USER',
            style: small.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.paleBlush,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _initials,
                  textScaler: TextScaler.noScaling,
                  style: AppTextStyles.avatar.copyWith(
                    fontSize: 13,
                    color: AppColors.burgundy,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.itemTitle.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: const ShapeDecoration(
                        color: AppColors.successTint,
                        shape: StadiumBorder(),
                      ),
                      child: Text(
                        'Verified Email',
                        style: small.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.successGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Email and phone on one line. When there is no room the phone
          // moves to the next line whole, so neither is split.
          Wrap(
            children: [
              Text('${details.reporterEmail} · ', style: small),
              Text(details.reporterPhone, style: small),
            ],
          ),
          const SizedBox(height: 2),
          Text(_note, style: small),
        ],
      ),
    );
  }
}
