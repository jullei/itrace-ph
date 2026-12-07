import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../slot1_public_access/services/account_service.dart';
import '../../../slot1_public_access/views/widgets/form_parts.dart';
import 'dashboard_parts.dart';
import 'slot4_colors.dart';
import 'slot4_page.dart';

/// The round photo with the user's initials (Figma 4.13, 4.14).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.initials, this.size = 52});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.blushPink,
          shape: BoxShape.circle,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initials,
            style: AppType.titleSmall.copyWith(
              fontSize: size * 0.34,
              color: AppColors.deepBurgundy,
            ),
          ),
        ),
      ),
    );
  }
}

/// Initials, full name, email and role (Figma 4.13).
class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({
    super.key,
    required this.initials,
    required this.name,
    required this.email,
    required this.roleLabel,
  });

  final String initials;
  final String name;
  final String email;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          InitialsAvatar(initials: initials),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppType.section.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: AppType.small.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs - 2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.paleBlush,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  child: Text(
                    roleLabel,
                    style: AppType.captionStrong.copyWith(
                      fontSize: 11,
                      color: AppColors.deepBurgundy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "ACCOUNT", "NOTIFICATION PREFERENCES", ... above a group of rows.
class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: AppType.captionStrong.copyWith(
          color: AppColors.textMuted,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// A white card holding rows, with a line between them.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: AppSpacing.md,
                endIndent: AppSpacing.md,
                color: Slot4Colors.line,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// The light square behind a row's icon.
class _RowIcon extends StatelessWidget {
  const _RowIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Slot4Colors.recommendedTint,
        borderRadius: BorderRadius.circular(AppRadii.sm + 2),
      ),
      child: Icon(icon, size: 19, color: AppColors.burgundy),
    );
  }
}

/// One row of a group: an icon, a title, an optional second line and
/// something at the end (a chevron, a badge or a switch).
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            _RowIcon(icon),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppType.body.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textDark,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppType.small.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.xs),
              trailing!,
            ],
          ],
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// The ">" at the end of a row that opens a screen.
class SettingsChevron extends StatelessWidget {
  const SettingsChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.chevron_right_rounded,
      size: 22,
      color: Slot4Colors.subtle,
    );
  }
}

/// "Verified" and a lock: the email is verified and cannot be changed.
class VerifiedEmailBadge extends StatelessWidget {
  const VerifiedEmailBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: AppColors.successTint,
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Text(
            'Verified',
            style: AppType.captionStrong.copyWith(
              color: AppColors.successGreen,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        const Icon(
          Icons.lock_outline_rounded,
          size: 16,
          color: Slot4Colors.subtle,
          semanticLabel: "Can't be changed",
        ),
      ],
    );
  }
}

/// A row with a switch, such as "Push notifications". The whole row
/// toggles it.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  void _toggle() {
    HapticFeedback.selectionClick();
    onChanged(!value);
  }

  @override
  Widget build(BuildContext context) {
    final bool isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    return Semantics(
      toggled: value,
      label: title,
      excludeSemantics: true,
      onTap: _toggle,
      child: SettingsRow(
        icon: icon,
        title: title,
        onTap: _toggle,
        // The iPhone's own switch on iOS; the Figma switch elsewhere.
        trailing: isIOS
            ? CupertinoSwitch(
                value: value,
                activeTrackColor: AppColors.burgundy,
                onChanged: (_) => _toggle(),
              )
            : AppSwitch(value: value),
      ),
    );
  }
}

/// Grey text under a group.
class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        text,
        style: AppType.caption.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

/// A field that is shown but cannot be changed in the app, such as the
/// email address (Figma 4.14).
class LockedField extends StatelessWidget {
  const LockedField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "$label, $value, can't be changed",
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AppType.label.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: AppSpacing.xs - 2),
          Container(
            constraints: const BoxConstraints(minHeight: AppSizes.field),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: Slot4Colors.greyTint,
              border: Border.all(color: AppColors.softGrey),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: AppType.input.copyWith(
                      color: AppColors.stoneGrey,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: Slot4Colors.subtle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A question with two buttons: the filled one goes ahead, the outlined one
/// stays (Figma 4.16 and 4.22). From the bottom on phones, as a dialog on
/// wider windows.
class ConfirmSheet extends StatelessWidget {
  const ConfirmSheet({
    super.key,
    this.icon,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    this.confirmColor = AppColors.textDark,
  });

  final IconData? icon;
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;

  /// The go-ahead button's color: dark by default, red for Log out.
  final Color confirmColor;

  /// True only when [confirmLabel] was chosen.
  static Future<bool> show(
    BuildContext context, {
    IconData? icon,
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
    Color confirmColor = AppColors.textDark,
  }) async {
    final bool? answer = await showSlot4Sheet<bool>(
      context,
      builder: (context) => ConfirmSheet(
        icon: icon,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        confirmColor: confirmColor,
      ),
    );
    return answer ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xl,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Center(
                child: CircleIcon(
                  icon!,
                  size: 48,
                  background: AppColors.paleBlush,
                  color: AppColors.burgundy,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppType.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: confirmColor,
                foregroundColor: AppColors.pureWhite,
              ),
              child: Text(confirmLabel, textAlign: TextAlign.center),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(cancelLabel, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list to pick from, shown from the bottom; the current choice has a
/// check. As on Create Account.
class OptionSheet extends StatelessWidget {
  const OptionSheet({
    super.key,
    required this.title,
    required this.options,
    required this.current,
  });

  final String title;
  final List<String> options;
  final String current;

  /// The chosen option, or null when the sheet closed without a choice.
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<String> options,
    required String current,
  }) {
    return showSlot4Sheet<String>(
      context,
      showDragHandle: true,
      builder: (context) =>
          OptionSheet(title: title, options: options, current: current),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Text(
              title,
              style: AppType.section.copyWith(color: AppColors.textDark),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              children: [
                for (final String option in options)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    title: Text(
                      option,
                      style: AppType.input.copyWith(
                        color: option == current
                            ? AppColors.burgundy
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: option == current
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.burgundy,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the profile could not be loaded, with Retry.
class ProfileLoadError extends StatelessWidget {
  const ProfileLoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const CircleIcon(Icons.wifi_off_rounded, size: 56),
          const SizedBox(height: AppSpacing.sm),
          Text(
            connectionProblemMessage,
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: FilledButton.styleFrom(minimumSize: const Size(160, 44)),
          ),
        ],
      ),
    );
  }
}

/// Opens a Slot 4 sheet: from the bottom on phones, as a dialog on wider
/// windows ([Slot4Breakpoints.isWide]), the same way as the Admin screens.
Future<T?> showSlot4Sheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool showDragHandle = false,
}) {
  if (Slot4Breakpoints.isWide(context)) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.pureWhite,
        insetPadding: const EdgeInsets.all(AppSpacing.xl),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: builder(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: showDragHandle,
    useSafeArea: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: builder,
  );
}
