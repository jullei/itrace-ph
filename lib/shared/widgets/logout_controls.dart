import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_type.dart';
import 'app_rail.dart';

/// The Log out button of every role: a Burgundy outline with the log out
/// icon, as wide as its column.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, required this.onPressed, this.isBusy = false});

  final VoidCallback? onPressed;

  /// Logging out has started: the button shows a small spinner and waits.
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isBusy ? null : onPressed,
      icon: isBusy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.logout_rounded, size: 20),
      label: const Text('Log out'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.burgundy,
        side: const BorderSide(color: AppColors.burgundy, width: 1.5),
      ),
    );
  }
}

/// The Log out question of every role: the same icon, title and buttons
/// (Confirm Logout, Cancel). Only the [message] says where the person goes
/// next.
class LogoutConfirm extends StatelessWidget {
  const LogoutConfirm({super.key, required this.message});

  static const String title = 'Log out of iTracePH?';

  final String message;

  /// Shows [LogoutConfirm] with [message]. Returns true only if the person
  /// confirmed.
  static Future<bool> show(BuildContext context, {required String message}) =>
      present(context, LogoutConfirm(message: message));

  /// Shows [child] (a [LogoutConfirm], or a widget that builds one) from the
  /// bottom on phones and as a centered dialog on wider windows.
  static Future<bool> present(BuildContext context, Widget child) async {
    final bool? answer = AppBreakpoints.isWide(context)
        ? await showDialog<bool>(
            context: context,
            builder: (context) => Dialog(
              backgroundColor: AppColors.pureWhite,
              insetPadding: const EdgeInsets.all(AppSpacing.xl),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.xl),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: child,
              ),
            ),
          )
        : await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: AppColors.pureWhite,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadii.xl),
              ),
            ),
            builder: (context) => child,
          );
    return answer ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xl,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.paleBlush,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  size: 24,
                  color: AppColors.burgundy,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppType.titleSmall.copyWith(color: AppColors.textDark),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.burgundy,
                foregroundColor: AppColors.pureWhite,
              ),
              child: const Text('Confirm Logout'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.burgundy,
                side: const BorderSide(color: AppColors.burgundy, width: 1.5),
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
