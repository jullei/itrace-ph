import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import 'dashed_border.dart';
import 'slot4_colors.dart';

/// A round icon, as on the Slot 4 cards (Figma "icon tile").
class CircleIcon extends StatelessWidget {
  const CircleIcon(
    this.icon, {
    super.key,
    this.size = 40,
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
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, size: size / 2, color: color),
    );
  }
}

/// A white card with a thin border; with [onTap], the whole card is a
/// button.
class Slot4Card extends StatelessWidget {
  const Slot4Card({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
    this.color = AppColors.pureWhite,
    this.borderColor = Slot4Colors.line,
    this.semanticsLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;

  /// Null draws no border.
  final Color? borderColor;
  final String? semanticsLabel;

  static final BorderRadius radius = BorderRadius.circular(AppRadii.lg);

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(padding: padding, child: child);
    return Semantics(
      button: onTap != null,
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      // The card's own tap, since its parts are hidden from screen readers.
      onTap: semanticsLabel != null ? onTap : null,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// A section title, with an optional link on the right ("See all").
class Slot4SectionTitle extends StatelessWidget {
  const Slot4SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppType.section.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.burgundy,
              minimumSize: const Size(48, 36),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              textStyle: AppType.label,
            ),
            child: Text(action!),
          ),
      ],
    );
  }
}

/// Initials, "Hello," and the first name, with the notification bell
/// (Figma 4.1).
class DashboardGreeting extends StatelessWidget {
  const DashboardGreeting({
    super.key,
    required this.initials,
    required this.firstName,
    required this.badge,
    required this.onBell,
  });

  final String initials;
  final String firstName;

  /// The unread count on the bell, or null for none.
  final String? badge;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.blushPink,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: AppType.titleSmall.copyWith(
                fontSize: 17,
                color: AppColors.deepBurgundy,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello,',
                style: AppType.small.copyWith(color: AppColors.textMuted),
              ),
              Text(
                firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.title.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        _Bell(badge: badge, onTap: onBell),
      ],
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell({required this.badge, required this.onTap});

  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = badge == null
        ? 'Notifications'
        : 'Notifications, $badge unread';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Material(
              color: AppColors.pureWhite,
              shape: const CircleBorder(
                side: BorderSide(color: Slot4Colors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.notifications_none_rounded,
                    size: 22,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                top: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 20,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: const ShapeDecoration(
                      color: AppColors.burgundy,
                      shape: StadiumBorder(),
                    ),
                    // Stays small enough to sit on the bell with large text.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: Text(
                        badge!,
                        style: AppType.nav.copyWith(
                          color: AppColors.pureWhite,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

/// The red card with Report Now (Figma 4.1).
class ReportNowCard extends StatelessWidget {
  const ReportNowCard({super.key, required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.burgundy,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Report Now moves below the icon if very large text needs room.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.xs,
            children: [
              const CircleIcon(
                Icons.verified_user_outlined,
                size: 38,
                background: Slot4Colors.heroIconTint,
                color: AppColors.deepBurgundy,
              ),
              Material(
                color: AppColors.pureWhite,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onReport,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 114,
                      minHeight: 38,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          'Report Now',
                          style: AppType.bodyStrong.copyWith(
                            color: AppColors.burgundy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Been scammed or saw a crime?\nReport it safely.',
            style: AppType.title.copyWith(
              fontSize: 17,
              height: 1.2,
              color: AppColors.pureWhite,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          Text(
            'Officers in your city will review it.',
            style: AppType.caption.copyWith(color: AppColors.paleBlush),
          ),
        ],
      ),
    );
  }
}

/// A card with a round icon, a title, a line under it and a chevron: the
/// Action Needed banner, Continue Your Draft and Submit Incident Report.
class RowCard extends StatelessWidget {
  const RowCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconBackground = AppColors.paleBlush,
    this.iconColor = AppColors.burgundy,
    this.textColor = AppColors.textDark,
    this.subtitleColor = AppColors.textMuted,
    this.chevronColor = Slot4Colors.subtle,
    this.color = AppColors.pureWhite,
    this.borderColor = Slot4Colors.line,
    this.dashed = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color iconBackground;
  final Color iconColor;
  final Color textColor;
  final Color subtitleColor;
  final Color chevronColor;
  final Color color;

  /// Null draws no border.
  final Color? borderColor;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final Widget card = Slot4Card(
      onTap: onTap,
      color: color,
      borderColor: dashed ? null : borderColor,
      semanticsLabel: '$title. $subtitle',
      child: Row(
        children: [
          CircleIcon(icon, background: iconBackground, color: iconColor),
          const SizedBox(width: AppSpacing.sm - 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.bodyStrong.copyWith(color: textColor),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppType.caption.copyWith(color: subtitleColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(Icons.chevron_right_rounded, size: 18, color: chevronColor),
        ],
      ),
    );
    if (!dashed || borderColor == null) return card;
    return DashedBorder(color: borderColor!, child: card);
  }
}

/// Total, Needs More Information and Resolved (Figma 4.1). With [hidden],
/// grey blocks stand in for the numbers until they load (Figma 4.3).
class GlanceCounts extends StatelessWidget {
  const GlanceCounts({
    super.key,
    this.total = 0,
    this.needsMoreInformation = 0,
    this.resolved = 0,
    this.hidden = false,
  });

  final int total;
  final int needsMoreInformation;
  final int resolved;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    // Equal heights even if a label wraps with large text.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm - 2,
        children: [
          Expanded(
            child: _Count(
              value: total,
              label: 'Total',
              background: AppColors.pureWhite,
              color: AppColors.textDark,
              border: Slot4Colors.line,
              hidden: hidden,
            ),
          ),
          Expanded(
            child: _Count(
              value: needsMoreInformation,
              label: 'Needs More\nInformation',
              background: AppColors.paleBlush,
              color: AppColors.deepBurgundy,
              hidden: hidden,
            ),
          ),
          Expanded(
            child: _Count(
              value: resolved,
              label: 'Resolved',
              background: AppColors.successTint,
              color: AppColors.successGreen,
              hidden: hidden,
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({
    required this.value,
    required this.label,
    required this.background,
    required this.color,
    required this.hidden,
    this.border,
  });

  final int value;
  final String label;
  final Color background;
  final Color color;
  final Color? border;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: hidden
          ? '${label.replaceAll('\n', ' ')}: not loaded'
          : '${label.replaceAll('\n', ' ')}: $value',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: border == null ? null : Border.all(color: border!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hidden)
              Container(
                width: 30,
                height: 22,
                margin: const EdgeInsets.only(top: 4, bottom: 4),
                decoration: BoxDecoration(
                  color: background == AppColors.pureWhite
                      ? Slot4Colors.hiddenCount
                      : AppColors.pureWhite.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                ),
              )
            else
              Text(
                '$value',
                style: AppType.headline.copyWith(
                  color: color,
                  letterSpacing: 0,
                ),
              ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              style: AppType.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A shortcut tile: a round icon and a two-line label (Figma 4.1).
class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      onTap: onTap,
      semanticsLabel: label.replaceAll('\n', ' '),
      child: Row(
        children: [
          CircleIcon(icon),
          const SizedBox(width: AppSpacing.sm - 2),
          Expanded(
            child: Text(
              label,
              style: AppType.body.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The message and Retry shown when the reports could not be loaded
/// (Figma 4.3).
class DashboardLoadError extends StatelessWidget {
  const DashboardLoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          const CircleIcon(Icons.wifi_off_rounded, size: 56),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Unable to load your reports.',
            textAlign: TextAlign.center,
            style: AppType.bodyStrong.copyWith(
              fontSize: 15,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Check your connection and try again.',
            textAlign: TextAlign.center,
            style: AppType.small.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(160, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Recent Activity for a user with no reports yet (Figma 4.2).
class NoReportsCard extends StatelessWidget {
  const NoReportsCard({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        18,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        children: [
          const CircleIcon(Icons.description_outlined, size: 52),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'No reports yet',
            textAlign: TextAlign.center,
            style: AppType.bodyStrong.copyWith(
              fontSize: 15,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Reports you file will show up here.',
            textAlign: TextAlign.center,
            style: AppType.caption.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            onPressed: onStart,
            style: FilledButton.styleFrom(
              minimumSize: const Size(200, 40),
              textStyle: AppType.label,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
            ),
            child: const Text('Start a Report'),
          ),
        ],
      ),
    );
  }
}
