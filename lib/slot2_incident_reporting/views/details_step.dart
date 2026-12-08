import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/utils/ph_phone.dart';
import '../controllers/report_flow_controller.dart';
import '../models/report_form_models.dart';
import 'widgets/flow_widgets.dart';

/// Step 1 of 3: What happened? (Figma Slot 2, Incident details.)
class DetailsStep extends StatelessWidget {
  const DetailsStep({super.key, required this.controller});

  final ReportFlowController controller;

  Future<void> _pickDateTime(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime initial = controller.incidentAt ?? now;
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (date == null || !context.mounted) return;
    final TimeOfDay? time = await showModalBottomSheet<TimeOfDay>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TimeSheet(initial: TimeOfDay.fromDateTime(initial)),
    );
    if (time == null) return;
    DateTime picked = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    // "Cannot be in the future": a later time today is set to right now.
    if (picked.isAfter(now)) {
      picked = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    }
    controller.update(() => controller.incidentAt = picked);
    controller.clearError('incidentAt');
  }

  @override
  Widget build(BuildContext context) {
    final ReportFlowController c = controller;
    final ReportFormMeta meta = c.meta!;
    final Map<String, String> err = c.fieldErrors;
    const SizedBox gap = SizedBox(height: AppSpacing.md);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (c.showMissingBanner) ...[
          NoticeBanner(
            title: 'Some required details are missing',
            lines: [
              'Fill in the ${err.length} ${err.length == 1 ? 'field' : 'fields'} marked below to continue.',
            ],
          ),
          gap,
        ],
        Text('What happened?', style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
        const SizedBox(height: 4),
        Text(
          'Tell us the basics. You can add proof on the next step.',
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        gap,
        const FieldLabel('Incident type', required: true),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final IncidentCategory cat in meta.categories)
              _TypeChip(
                label: cat.name,
                selected: c.categoryId == cat.id,
                hasError: err.containsKey('categoryId'),
                onTap: () {
                  c.update(() => c.categoryId = cat.id);
                  c.clearError('categoryId');
                },
              ),
          ],
        ),
        FieldError(err['categoryId']),
        if (c.isOtherCategory) ...[
          gap,
          FormInput(
            label: 'Specify the incident type',
            required: true,
            controller: c.categoryOther,
            hint: 'Type the incident type',
            maxLength: 100,
            error: err['categoryOther'],
            onChanged: () => c.clearError('categoryOther'),
          ),
        ],
        gap,
        const FieldLabel('Date and time', required: true),
        Semantics(
          button: true,
          label: 'Date and time',
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.md),
            onTap: () => _pickDateTime(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: err.containsKey('incidentAt') ? AppColors.burgundy : AppColors.paleBlush,
                  width: 1.266,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.incidentAt == null
                          ? 'Select date and time'
                          : ReportDates.dateTime(c.incidentAt!),
                      style: AppTextStyles.input.copyWith(
                        color: c.incidentAt == null ? AppColors.textMuted : AppColors.textDark,
                      ),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ),
        FieldError(err['incidentAt']),
        gap,
        FormInput(
          label: 'Description',
          required: true,
          controller: c.description,
          hint: 'Describe what happened, who was involved and what was lost.',
          maxLines: 5,
          maxLength: ReportFlowController.descriptionMax,
          error: err['description'],
          helper: 'Never include passwords or OTPs.',
          onChanged: () => c.clearError('description'),
        ),
        gap,
        FormSelect<int>(
          label: 'City (within NCR)',
          required: true,
          hint: 'Select city or municipality',
          items: {for (final CityOption o in meta.cities) o.id: o.name},
          value: c.cityId,
          error: err['cityId'],
          onChanged: (v) {
            c.update(() => c.cityId = v);
            c.clearError('cityId');
          },
        ),
        gap,
        FormSelect<String>(
          label: 'Platform',
          optional: true,
          hint: 'Select platform',
          items: {for (final String p in meta.platforms) p: p},
          value: c.platform,
          onChanged: (v) => c.update(() => c.platform = v),
        ),
        if (c.isOtherPlatform) ...[
          gap,
          FormInput(
            label: 'Please specify',
            controller: c.platformOther,
            hint: 'Please specify',
            maxLength: 100,
            error: err['platformOther'],
            onChanged: () => c.clearError('platformOther'),
          ),
        ],
        gap,
        FormInput(
          label: 'Scammer contact no.',
          optional: true,
          controller: c.contact,
          hint: 'e.g. 0917 000 0000',
          keyboardType: TextInputType.phone,
          helper: 'Adding a contact number helps find related reports.',
          error: err['suspectContact'],
          // Only what a phone number can hold: digits, +, -, spaces, brackets.
          formatters: [
            FilteringTextInputFormatter.allow(PhPhone.allowedCharacters),
            LengthLimitingTextInputFormatter(PhPhone.maxTypedLength),
          ],
          onChanged: () => c.clearError('suspectContact'),
        ),
        gap,
        FormSelect<String>(
          label: 'E-wallet',
          optional: true,
          hint: 'Select e-wallet',
          items: {for (final String w in meta.ewallets) w: w},
          value: c.ewallet,
          onChanged: (v) => c.update(() => c.ewallet = v),
        ),
        if (c.isOtherEwallet) ...[
          gap,
          FormInput(
            label: 'Specify the e-wallet',
            required: true,
            controller: c.ewalletOther,
            hint: 'Name of e-wallet',
            maxLength: 50,
            error: err['ewalletOther'],
            onChanged: () => c.clearError('ewalletOther'),
          ),
        ],
        gap,
        FormInput(
          label: 'Suspect name',
          optional: true,
          controller: c.suspectName,
          hint: 'e.g. name used by the scammer',
          maxLength: 100,
        ),
        gap,
        FormInput(
          label: 'Suspect link',
          optional: true,
          controller: c.suspectLink,
          hint: 'Paste a profile or page link',
          keyboardType: TextInputType.url,
          maxLength: 300,
        ),
        gap,
        FormInput(
          label: 'Amount lost (₱)',
          optional: true,
          controller: c.amount,
          hint: '₱ 0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: err['amountLost'],
          // Digits, a decimal point and thousands commas only.
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,₱ ]'))],
          onChanged: () => c.clearError('amountLost'),
        ),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.selected, required this.hasError, required this.onTap});

  final String label;
  final bool selected;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.paleBlush : AppColors.pureWhite,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: selected || hasError ? AppColors.burgundy : AppColors.paleBlush,
              width: 1.266,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check, size: 14, color: AppColors.burgundy),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: AppTextStyles.small.copyWith(
                  color: selected ? AppColors.burgundy : AppColors.textDark,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Time entry: scroll the wheels or type the hour and minute. The two stay
/// in sync, so typing moves the wheels and scrolling fills in the boxes.
class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.initial});

  final TimeOfDay initial;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  static const double _itemExtent = 40;
  static const double _wheelHeight = 150;

  late final TextEditingController _hour;
  late final TextEditingController _minute;
  late final FixedExtentScrollController _hourWheel;
  late final FixedExtentScrollController _minuteWheel;
  late final FixedExtentScrollController _periodWheel;
  final FocusNode _minuteFocus = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    final int h12 = widget.initial.hourOfPeriod == 0 ? 12 : widget.initial.hourOfPeriod;
    final int minute = widget.initial.minute;
    _hour = TextEditingController(text: h12.toString());
    _minute = TextEditingController(text: minute.toString().padLeft(2, '0'));
    _hourWheel = FixedExtentScrollController(initialItem: h12 - 1);
    _minuteWheel = FixedExtentScrollController(initialItem: minute);
    _periodWheel = FixedExtentScrollController(
      initialItem: widget.initial.period == DayPeriod.pm ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    _hourWheel.dispose();
    _minuteWheel.dispose();
    _periodWheel.dispose();
    _minuteFocus.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  // Typing -> wheels.
  void _hourTyped(String v) {
    _clearError();
    final int? h = int.tryParse(v);
    if (h != null && h >= 1 && h <= 12 && _hourWheel.hasClients) {
      _hourWheel.animateToItem(
        h - 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    }
    // Jump to minutes once the hour can't get any longer.
    if (v.length == 2 || (h != null && h > 1)) {
      _minuteFocus.requestFocus();
      _minute.selection = TextSelection(baseOffset: 0, extentOffset: _minute.text.length);
    }
  }

  void _minuteTyped(String v) {
    _clearError();
    final int? m = int.tryParse(v);
    if (m != null && m >= 0 && m <= 59 && _minuteWheel.hasClients) {
      _minuteWheel.animateToItem(
        m,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    }
  }

  // Wheels -> typing. Skipped when the box already holds the same number,
  // so scrolling never rewrites what the person is in the middle of typing.
  void _hourScrolled(int index) {
    _clearError();
    if (int.tryParse(_hour.text) != index + 1) _hour.text = '${index + 1}';
  }

  void _minuteScrolled(int index) {
    _clearError();
    if (int.tryParse(_minute.text) != index) {
      _minute.text = index.toString().padLeft(2, '0');
    }
  }

  void _done() {
    final int? h = int.tryParse(_hour.text);
    final int? m = int.tryParse(_minute.text);
    if (h == null || h < 1 || h > 12) {
      setState(() => _error = 'Enter an hour from 1 to 12.');
      return;
    }
    if (m == null || m < 0 || m > 59) {
      setState(() => _error = 'Enter minutes from 00 to 59.');
      return;
    }
    final bool pm = _periodWheel.selectedItem == 1;
    Navigator.of(context).pop(TimeOfDay(hour: (h % 12) + (pm ? 12 : 0), minute: m));
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required ValueChanged<String> onChanged,
    FocusNode? focusNode,
    TextInputAction action = TextInputAction.next,
  }) {
    return SizedBox(
      width: 84,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        textInputAction: action,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        style: AppTextStyles.heading.copyWith(color: AppColors.textDark),
        onTap: () => controller.selection =
            TextSelection(baseOffset: 0, extentOffset: controller.text.length),
        onChanged: onChanged,
        onSubmitted: (_) => action == TextInputAction.done ? _done() : null,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.pureWhite,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
            borderSide: const BorderSide(color: AppColors.paleBlush, width: 1.266),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
            borderSide: const BorderSide(color: AppColors.burgundy, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required List<String> labels,
    required ValueChanged<int> onChanged,
    double width = 72,
  }) {
    return SizedBox(
      width: width,
      height: _wheelHeight,
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: _itemExtent,
        diameterRatio: 1.4,
        squeeze: 1.1,
        useMagnifier: false,
        selectionOverlay: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.paleBlush.withAlpha(110),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
          ),
        ),
        onSelectedItemChanged: onChanged,
        children: [
          for (final String l in labels)
            Center(
              child: Text(l, style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Time of incident', style: AppTextStyles.title.copyWith(color: AppColors.textDark)),
            const SizedBox(height: 4),
            Text(
              'Scroll the wheels or tap a box to type.',
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _numberField(controller: _hour, label: 'Hour', onChanged: _hourTyped),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(':', style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
                ),
                _numberField(
                  controller: _minute,
                  label: 'Minute',
                  focusNode: _minuteFocus,
                  action: TextInputAction.done,
                  onChanged: _minuteTyped,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _wheel(
                  controller: _hourWheel,
                  labels: [for (int h = 1; h <= 12; h++) '$h'],
                  onChanged: _hourScrolled,
                ),
                _wheel(
                  controller: _minuteWheel,
                  labels: [for (int m = 0; m < 60; m++) m.toString().padLeft(2, '0')],
                  onChanged: _minuteScrolled,
                ),
                _wheel(
                  controller: _periodWheel,
                  labels: const ['AM', 'PM'],
                  onChanged: (_) => _clearError(),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.small.copyWith(color: AppColors.burgundy),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: _done, child: const Text('Done')),
          ],
        ),
      ),
    );
  }
}
