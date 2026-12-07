import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../models/admin_models.dart';
import '../../models/reporting_dashboard.dart';
import '../widgets/dashboard_parts.dart';
import '../widgets/profile_parts.dart';
import '../widgets/slot4_colors.dart';
import 'admin_shell.dart';

/// Colors of the Admin screens that have no color style name in Figma.
abstract final class AdminColors {
  static const Color pendingTint = Color(0xFFFFF4D6);
  static const Color pending = Color(0xFF8A6412);
  static const Color officerTint = Color(0xFFE1ECFA);
  static const Color officer = Color(0xFF1F4C8F);
  static const Color suspendedTint = Color(0xFFFBDDDB);
}

/// "Nov 22".
String adminDay(DateTime date) =>
    '${DashboardDates.months[date.month - 1]} ${date.day}';

/// "Nov 22, 2026".
String adminDate(DateTime date) => '${adminDay(date)}, ${date.year}';

/// "10:15 AM".
String adminTime(DateTime date) {
  final int hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final String minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
}

/// A small rounded label: an incident type, a status or a role.
class AdminChip extends StatelessWidget {
  const AdminChip(
    this.label, {
    super.key,
    this.background = AppColors.paleBlush,
    this.color = AppColors.deepBurgundy,
  });

  const AdminChip.underReview({super.key})
    : label = 'Under Review',
      background = AdminColors.pendingTint,
      color = AdminColors.pending;

  const AdminChip.verified({super.key})
    : label = 'Verified',
      background = AppColors.successTint,
      color = AppColors.successGreen;

  const AdminChip.active({super.key})
    : label = 'Active',
      background = AppColors.successTint,
      color = AppColors.successGreen;

  const AdminChip.suspended({super.key})
    : label = 'Suspended',
      background = AdminColors.suspendedTint,
      color = AppColors.deepBurgundy;

  factory AdminChip.role(ManagedRole role, {Key? key}) =>
      role == ManagedRole.authorizedOfficer
      ? AdminChip(
          role.label,
          key: key,
          background: AdminColors.officerTint,
          color: AdminColors.officer,
        )
      : AdminChip(role.label, key: key);

  final String label;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Text(
        label,
        style: AppType.captionStrong.copyWith(fontSize: 11, color: color),
      ),
    );
  }
}

/// A count on the Admin Dashboard (Figma 4.23); a grey box until it loads.
class AdminCountTile extends StatelessWidget {
  const AdminCountTile({
    super.key,
    required this.label,
    required this.background,
    required this.color,
    this.value,
    this.onTap,
  });

  final int? value;
  final String label;
  final Color background;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: value == null ? '$label: not loaded' : '$label: $value',
      button: onTap != null,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.all(AppSpacing.md - 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (value == null)
                  Container(
                    width: 34,
                    height: 24,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite.withValues(alpha: 0.85),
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
                  style: AppType.small.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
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

/// A blue note with an info icon (Figma 4.26, 4.32, 4.40).
class AdminInfoNote extends StatelessWidget {
  const AdminInfoNote(this.text, {super.key, this.isGrey = false});

  final String text;

  /// The grey version, as under User Details (Figma 4.36).
  final bool isGrey;

  @override
  Widget build(BuildContext context) {
    final Color color = isGrey ? AppColors.textMuted : Slot4Colors.info;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: isGrey ? Slot4Colors.greyTint : Slot4Colors.infoTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: color),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(text, style: AppType.small.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// Nothing to show (Figma 4.24, 4.27).
class AdminEmpty extends StatelessWidget {
  const AdminEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          CircleIcon(icon, size: 52),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppType.small.copyWith(color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading failed, with Retry (Figma 4.25).
class AdminLoadError extends StatelessWidget {
  const AdminLoadError({
    super.key,
    required this.onRetry,
    this.title = 'Unable to load this page.',
  });

  final VoidCallback onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const CircleIcon(Icons.wifi_off_rounded, size: 56),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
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
            style: FilledButton.styleFrom(minimumSize: const Size(160, 44)),
          ),
        ],
      ),
    );
  }
}

/// Shown while a page loads.
class AdminLoading extends StatelessWidget {
  const AdminLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSpacing.xxl),
    child: Center(child: CircularProgressIndicator()),
  );
}

/// A report waiting for final review (Figma 4.23, 4.26).
class ScreeningCard extends StatelessWidget {
  const ScreeningCard({
    super.key,
    required this.item,
    required this.onReview,
    this.showChecks = true,
  });

  final ScreeningItem item;
  final VoidCallback onReview;
  final bool showChecks;

  @override
  Widget build(BuildContext context) {
    final TextStyle meta = AppType.small.copyWith(color: AppColors.textMuted);
    return Slot4Card(
      onTap: onReview,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: AdminChip(item.category)),
              const Spacer(),
              const AdminChip.underReview(),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 2),
          Text(
            showChecks
                ? '${item.referenceNo} · First screening by\n'
                      '${item.officerLabel} · ${item.city} · '
                      '${adminDay(item.screenedAt)}'
                : '${item.referenceNo} · ${item.officerLabel} · ${item.city}',
            style: meta,
          ),
          if (showChecks) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppColors.successGreen,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '5 of 5 checks',
                    style: AppType.small.copyWith(
                      color: AppColors.successGreen,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onReview,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.burgundy,
                    minimumSize: const Size(48, 36),
                    textStyle: AppType.label,
                  ),
                  child: const Text('Review'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A white card with a line between its rows, label on the left and value
/// on the right (Figma 4.28, 4.36).
class AdminFactsCard extends StatelessWidget {
  const AdminFactsCard({super.key, required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    return Slot4Card(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        children: [
          for (int i = 0; i < facts.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Slot4Colors.line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    facts[i].$1,
                    style: AppType.small.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      facts[i].$2,
                      textAlign: TextAlign.right,
                      style: AppType.body.copyWith(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A table for wider windows: a header row and tappable rows, inside a
/// white card. [flex] gives each column's share of the width.
class AdminTable extends StatelessWidget {
  const AdminTable({
    super.key,
    required this.columns,
    required this.flex,
    required this.rows,
  });

  final List<String> columns;
  final List<int> flex;
  final List<AdminTableRow> rows;

  @override
  Widget build(BuildContext context) {
    final TextStyle head = AppType.captionStrong.copyWith(
      color: AppColors.textMuted,
      letterSpacing: 0.4,
    );
    return Slot4Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Slot4Colors.greyTint,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                for (int i = 0; i < columns.length; i++)
                  Expanded(
                    flex: flex[i],
                    child: Text(columns[i].toUpperCase(), style: head),
                  ),
              ],
            ),
          ),
          for (int r = 0; r < rows.length; r++) ...[
            if (r > 0) const Divider(height: 1, color: Slot4Colors.line),
            InkWell(
              onTap: rows[r].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < rows[r].cells.length; i++)
                      Expanded(
                        flex: flex[i],
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: rows[r].cells[i],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AdminTableRow {
  const AdminTableRow({required this.cells, this.onTap});

  final List<Widget> cells;
  final VoidCallback? onTap;
}

/// Name with initials, for list rows and table cells.
class AdminPerson extends StatelessWidget {
  const AdminPerson({
    super.key,
    required this.initials,
    required this.name,
    this.detail,
    this.isMuted = false,
  });

  final String initials;
  final String name;
  final String? detail;

  /// Grey avatar, for suspended accounts (Figma 4.35).
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        isMuted
            ? CircleAvatar(
                radius: 20,
                backgroundColor: Slot4Colors.greyTint,
                child: Text(
                  initials,
                  style: AppType.label.copyWith(color: AppColors.textMuted),
                ),
              )
            : InitialsAvatar(initials: initials, size: 40),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
              ),
              if (detail != null)
                Text(
                  detail!,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.small.copyWith(color: AppColors.textMuted),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A question with a go-ahead and a Cancel button: from the bottom on
/// phones, as a dialog on wider windows (Figma 4.31, 4.38, 4.42).
abstract final class AdminConfirm {
  /// True only when [confirmLabel] was chosen.
  static Future<bool> show(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final bool? answer = await showAdminSheet<bool>(
      context,
      builder: (context) => AdminSheetBody(
        icon: icon,
        title: title,
        message: message,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.deepBurgundy,
            ),
            child: Text(confirmLabel),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }
}

/// The inside of an Admin sheet or dialog: an optional icon, the title,
/// a message, any fields, then the buttons.
class AdminSheetBody extends StatelessWidget {
  const AdminSheetBody({
    super.key,
    required this.title,
    required this.actions,
    this.icon,
    this.message,
    this.subtitle,
    this.fields = const [],
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final String? message;

  /// Fields between the message and the buttons.
  final List<Widget> fields;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final bool centered = icon != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (icon != null) ...[
            Center(child: CircleIcon(icon!, size: 48)),
            const SizedBox(height: AppSpacing.sm),
          ],
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: AppType.titleSmall.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: AppType.small.copyWith(color: AppColors.textMuted),
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              message!,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: AppType.body.copyWith(color: AppColors.textMuted),
            ),
          ],
          for (final Widget field in fields) ...[
            const SizedBox(height: AppSpacing.md),
            field,
          ],
          const SizedBox(height: AppSpacing.lg),
          for (int i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            actions[i],
          ],
        ],
      ),
    );
  }
}

/// A labeled box that opens a list to choose from (Reason, Assigned city).
class AdminPickerField extends StatelessWidget {
  const AdminPickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.options,
    required this.onChanged,
    this.isRequired = true,
    this.error,
  });

  final String label;
  final String hint;
  final String? value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final bool isRequired;
  final String? error;

  Future<void> _open(BuildContext context) async {
    final String? picked = await OptionSheet.show(
      context,
      title: label,
      options: options,
      current: value ?? '',
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final bool isRed = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminFieldLabel(label, isRequired: isRequired),
        const SizedBox(height: AppSpacing.xs - 2),
        Semantics(
          button: true,
          label: '$label: ${value ?? hint}',
          excludeSemantics: true,
          child: Material(
            color: AppColors.pureWhite,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              side: BorderSide(
                color: isRed ? AppColors.burgundy : AppColors.softGrey,
                width: isRed ? AppStroke.thick : AppStroke.thin,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.md),
              onTap: () => _open(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value ?? hint,
                        style: AppType.input.copyWith(
                          color: value == null
                              ? AppColors.stoneGrey
                              : AppColors.textDark,
                          fontWeight: value == null
                              ? FontWeight.w400
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.expand_more_rounded,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          Text(
            error!,
            style: AppType.small.copyWith(color: AppColors.burgundy),
          ),
        ],
      ],
    );
  }
}

/// A label above a field, with * when required.
class AdminFieldLabel extends StatelessWidget {
  const AdminFieldLabel(
    this.label, {
    super.key,
    this.isRequired = true,
    this.note,
  });

  final String label;
  final bool isRequired;

  /// Grey text after the label, such as "(optional)".
  final String? note;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          text: label,
          children: [
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.burgundy),
              ),
            if (note != null)
              TextSpan(
                text: '  $note',
                style: AppType.small.copyWith(color: AppColors.textMuted),
              ),
          ],
        ),
        style: AppType.label.copyWith(color: AppColors.textDark),
      ),
    );
  }
}

/// A box for a few lines of text: Note to officer, Details (Figma 4.32,
/// 4.37).
class AdminNoteField extends StatelessWidget {
  const AdminNoteField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    this.isRequired = true,
    this.note,
    this.helper,
    this.error,
    this.maxLength = 500,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final bool isRequired;
  final String? note;
  final String? helper;
  final String? error;
  final int maxLength;

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    final bool isRed = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminFieldLabel(label, isRequired: isRequired, note: note),
        const SizedBox(height: AppSpacing.xs - 2),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            minLines: 3,
            maxLines: 5,
            maxLength: maxLength,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: AppColors.burgundy,
            style: AppType.input.copyWith(color: AppColors.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppType.input.copyWith(
                color: AppColors.stoneGrey,
                fontWeight: FontWeight.w400,
              ),
              filled: true,
              fillColor: AppColors.pureWhite,
              isDense: true,
              counterText: '',
              contentPadding: const EdgeInsets.all(14),
              enabledBorder: _border(
                isRed ? AppColors.burgundy : AppColors.softGrey,
                isRed ? AppStroke.thick : AppStroke.thin,
              ),
              focusedBorder: _border(AppColors.burgundy, AppStroke.thick),
            ),
          ),
        ),
        if (error != null || helper != null) ...[
          const SizedBox(height: 4),
          Text(
            error ?? helper!,
            style: AppType.small.copyWith(
              color: isRed ? AppColors.burgundy : AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

/// Shows [message] at the bottom of the screen.
void showAdminMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
