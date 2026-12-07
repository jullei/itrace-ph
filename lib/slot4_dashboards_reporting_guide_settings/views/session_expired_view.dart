import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../slot1_public_access/views/widgets/auth_page.dart';
import 'widgets/dashboard_parts.dart';

/// Figma 4.18 Session expired (Final Paper 2.3.4.3 and 5.5).
///
/// The session has already ended and the protected screens are closed, so
/// nothing of the account is shown. Log in again opens the Log In Page.
class SessionExpiredView extends StatelessWidget {
  const SessionExpiredView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: ContentWidth(
              child: Entrance(
                child: Slot4Card(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: CircleIcon(
                          Icons.schedule_rounded,
                          size: 52,
                          background: AppColors.paleBlush,
                          color: AppColors.burgundy,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        header: true,
                        child: Text(
                          'Session expired',
                          textAlign: TextAlign.center,
                          style: AppType.titleSmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Your session has expired. Please log in again. '
                        "Changes you didn't save were not kept.",
                        textAlign: TextAlign.center,
                        style: AppType.body.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).pushReplacementNamed(AppRoutes.login),
                        child: const Text('Log in again'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
