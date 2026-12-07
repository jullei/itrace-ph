import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_motion.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../models/account_options.dart';
import 'auth_page.dart';

/// The full-width form button, filled or outlined (styles from the theme).
///
/// While [isLoading] is true it shows a spinner and ignores taps, but keeps
/// its color so it does not look disabled.
class FormButton extends StatelessWidget {
  const FormButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  }) : outlined = false;

  const FormButton.outlined({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  }) : outlined = true;

  final String label;

  /// Null makes the button grey and disabled.
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool outlined;

  static void _ignore() {}

  @override
  Widget build(BuildContext context) {
    final VoidCallback? action = isLoading && onPressed != null
        ? _ignore
        : onPressed;
    final Widget content = AnimatedSwitcher(
      duration: AppMotion.fast,
      child: isLoading
          ? SizedBox.square(
              key: const ValueKey<String>('loading'),
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: outlined ? AppColors.burgundy : AppColors.pureWhite,
              ),
            )
          : Text(
              label,
              key: const ValueKey<String>('label'),
              textAlign: TextAlign.center,
            ),
    );
    return outlined
        ? OutlinedButton(onPressed: action, child: content)
        : FilledButton(onPressed: action, child: content);
  }
}

/// The smaller Resend button.
class ResendButton extends StatelessWidget {
  const ResendButton({
    super.key,
    required this.label,
    required this.isWaiting,
    required this.onTap,
  });

  final String label;
  final bool isWaiting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadii.md);
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        constraints: const BoxConstraints(minHeight: AppSizes.buttonSmall),
        decoration: BoxDecoration(
          color: isWaiting ? AppColors.softGrey : AppColors.pureWhite,
          borderRadius: radius,
          border: Border.all(
            color: isWaiting ? AppColors.softGrey : AppColors.burgundy,
            width: AppStroke.thick,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppType.button.copyWith(
                    color: isWaiting ? AppColors.stoneGrey : AppColors.burgundy,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

/// "Don't have an account? Register": grey text with a red link.
class FooterLink extends StatelessWidget {
  const FooterLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
    this.isEnabled = true,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  /// Grey and still while it cannot be used yet.
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: AppType.body.copyWith(color: AppColors.textMuted)),
        Semantics(
          button: true,
          enabled: isEnabled,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            onTap: isEnabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxs + 2,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                action,
                style: AppType.bodyStrong.copyWith(
                  color: isEnabled ? AppColors.burgundy : AppColors.stoneGrey,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded square with an icon, used on cards and rows (Figma icon tiles).
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.size = AppSizes.iconTile,
    this.background = AppColors.paleBlush,
    this.color = AppColors.burgundy,
  });

  final IconData icon;
  final double size;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.55, color: color),
    );
  }
}

/// A large round icon at the top of a result or code screen.
class HeroIcon extends StatelessWidget {
  const HeroIcon({
    super.key,
    required this.icon,
    this.size = AppSizes.hero,
    this.background = AppColors.paleBlush,
    this.color = AppColors.deepBurgundy,
  });

  final IconData icon;
  final double size;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: size * 0.46, color: color),
      ),
    );
  }
}

/// White card with the support email.
class SupportEmailCard extends StatelessWidget {
  const SupportEmailCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        border: Border.all(color: AppColors.softGrey),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.mail_outline_rounded,
            size: AppSizes.iconSmall,
            color: AppColors.burgundy,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              supportEmail,
              style: AppType.bodyStrong.copyWith(color: AppColors.burgundy),
            ),
          ),
        ],
      ),
    );
  }
}

/// White card with a switch, such as "Push notifications".
class ToggleCard extends StatelessWidget {
  const ToggleCard({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  void _toggle() {
    HapticFeedback.selectionClick();
    onChanged(!value);
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadii.lg);
    final bool isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    return Semantics(
      toggled: value,
      label: title,
      excludeSemantics: true,
      onTap: _toggle,
      child: Material(
        color: AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.softGrey),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        description,
                        style: AppType.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                // The iPhone's own switch on iOS; the Figma switch elsewhere.
                isIOS
                    ? CupertinoSwitch(
                        value: value,
                        activeTrackColor: AppColors.burgundy,
                        onChanged: (_) => _toggle(),
                      )
                    : AppSwitch(value: value),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small switch drawn as in Figma: grey when off, red when on. The card
/// around it handles the tap.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.curve,
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? AppColors.burgundy : AppColors.warmGrey,
        borderRadius: BorderRadius.circular(13),
      ),
      child: AnimatedAlign(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: AppColors.pureWhite,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x29000000),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "I have read and agree to the Privacy Terms ..." with its checkbox.
class PrivacyCheckbox extends StatelessWidget {
  const PrivacyCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? error;

  void _set(bool checked) {
    HapticFeedback.selectionClick();
    onChanged(checked);
  }

  @override
  Widget build(BuildContext context) {
    const TextStyle linkStyle = TextStyle(
      fontWeight: FontWeight.w600,
      color: AppColors.burgundy,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          onTap: () => _set(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: Checkbox(
                    value: value,
                    onChanged: (checked) => _set(checked ?? false),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    splashRadius: 10,
                    side: error == null
                        ? null
                        : const BorderSide(
                            color: AppColors.burgundy,
                            width: AppStroke.thick,
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text.rich(
                      const TextSpan(
                        text: 'I have read and agree to the ',
                        children: [
                          TextSpan(text: 'Privacy Terms', style: linkStyle),
                          TextSpan(text: ' and acknowledge the '),
                          TextSpan(text: 'Privacy Notice', style: linkStyle),
                          TextSpan(text: '.'),
                        ],
                      ),
                      style: AppType.small.copyWith(color: AppColors.textDark),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedReveal(
          child: error == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: Text(
                    error!,
                    style: AppType.caption.copyWith(
                      color: AppColors.deepBurgundy,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// White card with a numbered square, one step of the Guide.
class GuideStepCard extends StatelessWidget {
  const GuideStepCard({
    super.key,
    required this.number,
    required this.title,
    required this.description,
  });

  final int number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        border: Border.all(color: AppColors.softGrey),
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.paleBlush,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Text(
              '$number',
              style: AppType.section.copyWith(color: AppColors.deepBurgundy),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  description,
                  style: AppType.small.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
