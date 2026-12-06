import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../models/guide_content.dart';
import 'dashboard_parts.dart';
import 'slot4_colors.dart';

/// Kinds of the colored notes on the guide screens.
enum GuideNoteKind { info, warning, official, form }

/// A colored note with an icon (Figma 4.5, 4.8, 4.9, 4.11).
class GuideNote extends StatelessWidget {
  const GuideNote({
    super.key,
    required this.kind,
    required this.message,
    this.title,
  });

  final GuideNoteKind kind;
  final String message;

  /// A bold first line, when the note has one.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color color, IconData icon) = switch (kind) {
      GuideNoteKind.info => (
        Slot4Colors.greyTint,
        AppColors.textMuted,
        Icons.info_outline_rounded,
      ),
      GuideNoteKind.warning => (
        AppColors.cream,
        AppColors.warningText,
        Icons.warning_amber_rounded,
      ),
      GuideNoteKind.official => (
        AppColors.paleBlush,
        AppColors.deepBurgundy,
        Icons.call_outlined,
      ),
      GuideNoteKind.form => (
        Slot4Colors.infoTint,
        Slot4Colors.info,
        Icons.info_outline_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 1),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (title != null)
                    TextSpan(
                      text: '$title\n',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  TextSpan(text: message),
                ],
              ),
              style: AppType.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// The four bars and "Step 2 of 4" at the top of a step (Figma 4.8–4.11).
class GuideProgress extends StatelessWidget {
  const GuideProgress({super.key, required this.step, this.total = 4});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $step of $total',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 6,
            children: [
              for (int i = 0; i < total; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i < step
                          ? AppColors.burgundy
                          : Slot4Colors.progressTrack,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Step $step of $total',
            style: AppType.captionStrong.copyWith(color: AppColors.burgundy),
          ),
        ],
      ),
    );
  }
}

/// The chosen incident type with Change (Figma 4.8–4.10).
class GuideTypeBar extends StatelessWidget {
  const GuideTypeBar({
    super.key,
    required this.icon,
    required this.name,
    required this.onChange,
  });

  final IconData icon;
  final String name;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: Slot4Colors.line),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.burgundy),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              name,
              style: AppType.small.copyWith(
                color: AppColors.textDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.burgundy,
              textStyle: AppType.label,
              minimumSize: const Size(48, 44),
            ),
            child: const Text('Change', semanticsLabel: 'Change incident type'),
          ),
        ],
      ),
    );
  }
}

/// The square icon, title and short text that open each step.
class GuideStepHeading extends StatelessWidget {
  const GuideStepHeading({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.paleBlush,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 22, color: AppColors.burgundy),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppType.headline.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(text, style: AppType.small.copyWith(color: AppColors.textMuted)),
      ],
    );
  }
}

/// A checkbox drawn as in Figma: red with a check when on.
class GuideCheckbox extends StatelessWidget {
  const GuideCheckbox({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: checked ? AppColors.burgundy : AppColors.pureWhite,
        borderRadius: BorderRadius.circular(5),
        border: checked
            ? null
            : Border.all(color: Slot4Colors.checkboxBorder, width: 1.5),
      ),
      child: checked
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.pureWhite)
          : null,
    );
  }
}

/// One evidence item of Step 1, checked by tapping anywhere on it.
class EvidenceCheckCard extends StatelessWidget {
  const EvidenceCheckCard({
    super.key,
    required this.item,
    required this.checked,
    required this.onTap,
  });

  final EvidenceItem item;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      label: '${item.title}. ${item.hint}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: const BorderSide(color: Slot4Colors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                GuideCheckbox(checked: checked),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: AppType.small.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.hint,
                        style: AppType.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One office of Step 3; the whole card opens its link outside the app.
class AuthorityCard extends StatelessWidget {
  const AuthorityCard({
    super.key,
    required this.authority,
    required this.icon,
    required this.recommended,
    required this.onTap,
  });

  final GuideAuthority authority;
  final IconData icon;
  final bool recommended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      link: true,
      label:
          '${recommended ? 'Recommended. ' : ''}${authority.name}. '
          '${authority.description}. ${authority.contactLine}. '
          'Opens outside the app',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: recommended ? Slot4Colors.recommendedTint : AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: recommended ? Slot4Colors.recommendedBorder : Slot4Colors.line,
            width: recommended ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              10,
              AppSpacing.sm,
              10,
            ),
            child: Row(
              children: [
                CircleIcon(
                  icon,
                  size: 34,
                  background: recommended
                      ? AppColors.pureWhite
                      : Slot4Colors.recommendedTint,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (recommended) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 3,
                          ),
                          decoration: const ShapeDecoration(
                            color: AppColors.burgundy,
                            shape: StadiumBorder(),
                          ),
                          child: Text(
                            'Recommended',
                            style: AppType.nav.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.pureWhite,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                      ],
                      Text(
                        authority.name,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        authority.description,
                        style: AppType.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        authority.contactLine,
                        style: AppType.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.burgundy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: AppColors.burgundy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One incident type on the type grid (Figma 4.6, 4.7).
class GuideTypeTile extends StatelessWidget {
  const GuideTypeTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label.replaceAll('\n', ' '),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? AppColors.paleBlush : AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.burgundy : Slot4Colors.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 11, 22, 11),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.pureWhite
                            : Slot4Colors.recommendedTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 17, color: AppColors.burgundy),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        style: AppType.small.copyWith(
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? AppColors.deepBurgundy
                              : AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Positioned(
                  top: 8,
                  right: 8,
                  child: CircleIcon(
                    Icons.check_rounded,
                    size: 16,
                    background: AppColors.burgundy,
                    color: AppColors.pureWhite,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
