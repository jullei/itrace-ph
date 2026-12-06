import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../models/banner_message.dart';
import 'auth_page.dart';

/// A rounded message above a form: red for errors, yellow for warnings and
/// blue for information. Screen readers announce it when it appears.
class FormBanner extends StatelessWidget {
  const FormBanner({super.key, required this.message});

  final BannerMessage message;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground, IconData icon) =
        switch (message.kind) {
          BannerKind.danger => (
            AppColors.paleBlush,
            AppColors.deepBurgundy,
            Icons.error_outline_rounded,
          ),
          BannerKind.warning => (
            AppColors.cream,
            AppColors.warningText,
            Icons.warning_amber_rounded,
          ),
          BannerKind.info => (
            AppColors.statusInfoBackground,
            AppColors.statusInfoText,
            Icons.info_outline_rounded,
          ),
        };

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: foreground),
            const SizedBox(width: AppSpacing.sm - 2),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  message.text,
                  style: AppType.small.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [message] as a banner that slides in and out of a page column. Changing
/// the text cross-fades to the new one.
AnimatedReveal revealBanner(BannerMessage? message) {
  return AnimatedReveal(
    child: message == null
        ? null
        : FormBanner(key: ValueKey<String>(message.text), message: message),
  );
}
