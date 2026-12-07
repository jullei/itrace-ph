import 'package:flutter/material.dart';

import '../../../shared/widgets/logout_controls.dart';

/// Figma "Modal · Logout confirmation" (326:357), in the Log out design that
/// every role shares ([LogoutConfirm]).
class LogoutConfirmSheet extends StatelessWidget {
  const LogoutConfirmSheet({super.key});

  /// Returns true only if the person confirmed.
  static Future<bool> show(BuildContext context) =>
      LogoutConfirm.present(context, const LogoutConfirmSheet());

  @override
  Widget build(BuildContext context) {
    return const LogoutConfirm(
      message: 'You’ll be signed out and taken to the personnel login screen.',
    );
  }
}
