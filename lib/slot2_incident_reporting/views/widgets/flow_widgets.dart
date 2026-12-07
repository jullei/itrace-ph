import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/models/reporter_tab.dart';

/// "Step 1 of 3 · Incident details" with the three-segment progress bar.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.step, required this.label});

  final int step;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 1; i <= 3; i++) ...[
              Expanded(
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.burgundy : AppColors.paleBlush,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (i < 3) const SizedBox(width: 4),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Step $step of 3 · $label',
          style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

/// Small label above a field. A red star marks a required field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false, this.optional = false});

  final String text;
  final bool required;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          text: text,
          style: AppTextStyles.smallStrong.copyWith(color: AppColors.textDark),
          children: [
            if (required)
              const TextSpan(text: ' *', style: TextStyle(color: AppColors.burgundy)),
            if (optional)
              TextSpan(
                text: ' (optional)',
                style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}

/// Message under a field, in red.
class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        message!,
        style: AppTextStyles.small.copyWith(color: AppColors.burgundy),
      ),
    );
  }
}

OutlineInputBorder _border(Color color) => OutlineInputBorder(
  gapPadding: 0,
  borderRadius: BorderRadius.circular(AppRadii.md),
  borderSide: BorderSide(color: color, width: 1.266),
);

InputDecoration _decoration({String? hint, bool hasError = false, Widget? suffix, String? prefix}) {
  final Color side = hasError ? AppColors.burgundy : AppColors.paleBlush;
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.input.copyWith(color: AppColors.textMuted),
    prefixText: prefix,
    filled: true,
    fillColor: AppColors.pureWhite,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: _border(side),
    focusedBorder: _border(AppColors.burgundy),
    suffixIcon: suffix,
  );
}

/// Text box with its label, error text and optional counter.
class FormInput extends StatelessWidget {
  const FormInput({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.error,
    this.required = false,
    this.optional = false,
    this.maxLines = 1,
    this.maxLength,
    this.showCounter = true,
    this.keyboardType,
    this.prefix,
    this.helper,
    this.onChanged,
    this.formatters,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? error;
  final bool required;
  final bool optional;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final TextInputType? keyboardType;
  final String? prefix;
  final String? helper;
  final VoidCallback? onChanged;
  final List<TextInputFormatter>? formatters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, required: required, optional: optional),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            minLines: maxLines > 1 ? maxLines : null,
            keyboardType: keyboardType,
            inputFormatters: [
              if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
              ...?formatters,
            ],
            onChanged: (_) => onChanged?.call(),
            style: AppTextStyles.input.copyWith(color: AppColors.textDark),
            decoration: _decoration(hint: hint, hasError: error != null, prefix: prefix),
          ),
        ),
        if (maxLength != null && showCounter)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: ListenableBuilder(
                listenable: controller,
                builder: (_, _) => Text(
                  '${controller.text.length} / $maxLength',
                  style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
                ),
              ),
            ),
          ),
        if (helper != null && error == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(helper!, style: AppTextStyles.small.copyWith(color: AppColors.textMuted)),
          ),
        FieldError(error),
      ],
    );
  }
}

/// Drop-down with a label, as in the wireframe.
class FormSelect<T> extends StatelessWidget {
  const FormSelect({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    required this.value,
    required this.onChanged,
    this.error,
    this.required = false,
    this.optional = false,
  });

  final String label;
  final String hint;

  /// Value -> shown text.
  final Map<T, String> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? error;
  final bool required;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, required: required, optional: optional),
        Semantics(
          label: label,
          child: DropdownButtonFormField<T>(
            key: ValueKey<T?>(value),
            initialValue: items.containsKey(value) ? value : null,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textMuted),
            hint: Text(hint, style: AppTextStyles.input.copyWith(color: AppColors.textMuted)),
            style: AppTextStyles.input.copyWith(color: AppColors.textDark),
            dropdownColor: AppColors.pureWhite,
            decoration: _decoration(hasError: error != null),
            items: [
              for (final MapEntry<T, String> e in items.entries)
                DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
            ],
            onChanged: onChanged,
          ),
        ),
        FieldError(error),
      ],
    );
  }
}

/// Red/pink notice with an icon, a bold title and lines of detail.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({super.key, required this.title, this.lines = const []});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.error_outline, size: 18, color: AppColors.deepBurgundy),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyStrong.copyWith(color: AppColors.deepBurgundy)),
                for (final String l in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(l, style: AppTextStyles.small.copyWith(color: AppColors.deepBurgundy)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill used for statuses ("Submitted", "Not sent").
/// Square "JPG" / "PNG" / "PDF" badge on evidence rows.
class FileBadge extends StatelessWidget {
  const FileBadge(this.type, {super.key});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(type, style: AppTextStyles.tag.copyWith(color: AppColors.deepBurgundy)),
    );
  }
}

/// The bottom tab bar shown on every screen of the wireframe (Home is active).
/// Tapping a tab calls [onSelect]; the caller switches tabs (see ReporterTabs).
class ReportBottomNav extends StatelessWidget {
  const ReportBottomNav({super.key, required this.onSelect});

  final ValueChanged<ReporterTab> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, ReporterTab tab, {bool active = false}) {
      final String label = tab.label;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          child: InkWell(
            onTap: () => onSelect(tab),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: active ? AppColors.paleBlush : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 22, color: active ? AppColors.burgundy : AppColors.textMuted),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: AppTextStyles.small.copyWith(
                      fontSize: 11,
                      color: active ? AppColors.burgundy : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            children: [
              item(Icons.home_outlined, ReporterTab.home, active: true),
              item(Icons.format_list_bulleted, ReporterTab.myReports),
              item(Icons.import_contacts_outlined, ReporterTab.guide),
              item(Icons.person_outline, ReporterTab.profile),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {super.key, this.background, this.color});

  final String text;
  final Color? background;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? AppColors.statusNewBackground,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(text, style: AppTextStyles.tag.copyWith(color: color ?? AppColors.statusNewText)),
    );
  }
}

/// "Save as draft" style link button.
class LinkButton extends StatelessWidget {
  const LinkButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        child: Text(label, style: AppTextStyles.link.copyWith(color: AppColors.burgundy)),
      ),
    );
  }
}

/// Tile with a dashed border (Photo / PDF on Add Evidence).
class DashedTile extends StatelessWidget {
  const DashedTile({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: CustomPaint(
          painter: _DashedBorderPainter(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              children: [
                Icon(icon, color: AppColors.burgundy, size: 18),
                const SizedBox(height: 6),
                Text(label, style: AppTextStyles.smallStrong.copyWith(color: AppColors.deepBurgundy)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.burgundy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadii.lg)));
    for (final PathMetric m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 3), paint);
        d += 5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shows a bottom sheet with a grab handle and the content padded.
Future<T?> showFlowSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: AppColors.pureWhite,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(color: AppColors.warmGrey, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    ),
  );
}

/// Round icon, title and message used at the top of a sheet.
class SheetMessage extends StatelessWidget {
  const SheetMessage({super.key, required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.paleBlush,
          child: Icon(icon, color: AppColors.burgundy),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(title, style: AppTextStyles.title.copyWith(color: AppColors.textDark), textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text(message, style: AppTextStyles.body.copyWith(color: AppColors.textMuted), textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
