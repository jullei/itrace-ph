import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/utils/ph_phone.dart';
import '../../shared/widgets/app_rail.dart';
import '../controllers/report_flow_controller.dart';
import '../models/report_form_models.dart';
import 'widgets/flow_widgets.dart';

/// Step 1 of 3: What happened? (Figma Slot 2, Incident details.)
///
/// The fields are in three groups: the incident itself, where it happened,
/// and what is known about the scammer. On wider windows short fields sit
/// in pairs; on phones they stack.
class DetailsStep extends StatelessWidget {
  const DetailsStep({super.key, required this.controller});

  final ReportFlowController controller;

  Future<void> _pickDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime initial = controller.incidentDate ?? now;
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Date of the incident',
    );
    if (date != null) controller.setIncidentDate(date);
  }

  Future<void> _pickTime(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime? date = controller.incidentDate;
    final TimeOfDay? time = await _TimeSheet.show(
      context,
      initial: controller.incidentTime ?? TimeOfDay.fromDateTime(now),
      // Today: the time cannot be later than now.
      latest: date != null && DateUtils.isSameDay(date, now)
          ? TimeOfDay.fromDateTime(now)
          : null,
    );
    if (time != null) controller.setIncidentTime(time);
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PickerField(
                label: 'Date',
                value: c.incidentDate == null
                    ? null
                    : ReportDates.date(c.incidentDate!),
                placeholder: 'Select date',
                icon: Icons.calendar_today_outlined,
                hasError: err.containsKey('incidentAt') && c.incidentDate == null,
                onTap: () => _pickDate(context),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _PickerField(
                label: 'Time',
                value: c.incidentTime == null
                    ? null
                    : ReportDates.time(
                        DateTime(2000, 1, 1, c.incidentTime!.hour, c.incidentTime!.minute),
                      ),
                placeholder: 'Select time',
                icon: Icons.schedule_rounded,
                hasError: err.containsKey('incidentAt') &&
                    (c.incidentTime == null || c.incidentDate != null),
                onTap: () => _pickTime(context),
              ),
            ),
          ],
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
        const _SectionTitle('Where it happened'),
        _Pair(
          first: FormSelect<int>(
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
          second: FormSelect<String>(
            label: 'Platform',
            optional: true,
            hint: 'Select platform',
            items: {for (final String p in meta.platforms) p: p},
            value: c.platform,
            onChanged: (v) => c.update(() => c.platform = v),
          ),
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
        const _SectionTitle(
          'About the scammer',
          subtitle: 'Optional, but a contact number helps find related reports.',
        ),
        _Pair(
          first: FormInput(
            label: 'Scammer contact no.',
            optional: true,
            controller: c.contact,
            hint: 'e.g. ${PhPhone.mobileHint}',
            keyboardType: TextInputType.phone,
            helper: PhPhone.help,
            error: err['suspectContact'],
            formatters: [
              FilteringTextInputFormatter.allow(PhPhone.allowedCharacters),
              LengthLimitingTextInputFormatter(PhPhone.maxTypedLength),
            ],
            onChanged: () => c.clearError('suspectContact'),
          ),
          second: FormSelect<String>(
            label: 'E-wallet',
            optional: true,
            hint: 'Select e-wallet',
            items: {for (final String w in meta.ewallets) w: w},
            value: c.ewallet,
            onChanged: (v) => c.update(() => c.ewallet = v),
          ),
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
        _Pair(
          first: FormInput(
            label: 'Suspect name',
            optional: true,
            controller: c.suspectName,
            hint: 'e.g. name used by the scammer',
            maxLength: 100,
          ),
          second: FormInput(
            label: 'Suspect link',
            optional: true,
            controller: c.suspectLink,
            hint: 'Paste a profile or page link',
            keyboardType: TextInputType.url,
            maxLength: 300,
          ),
        ),
        gap,
        _Pair(
          first: FormInput(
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

/// A box that opens a picker, as Date or Time. [value] is shown once
/// picked, [placeholder] until then.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.hasError,
    required this.onTap,
  });

  final String label;
  final String? value;
  final String placeholder;
  final IconData icon;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, ${value ?? 'not set'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: hasError ? AppColors.burgundy : AppColors.paleBlush,
              width: 1.266,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textMuted),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  value ?? placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.input.copyWith(
                    color: value == null ? AppColors.textMuted : AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The title of a group of fields, with a line above it.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.subtitle});

  final String text;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1, thickness: 1, color: AppColors.softGrey),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              text,
              style: AppTextStyles.title.copyWith(color: AppColors.textDark),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Two short fields side by side on wider windows, one under the other on
/// phones.
class _Pair extends StatelessWidget {
  const _Pair({required this.first, this.second});

  final Widget first;

  /// Leave out to keep [first] at half width on wider windows.
  final Widget? second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              if (second != null) ...[
                const SizedBox(height: AppSpacing.md),
                second!,
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: second ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}

/// The time of the incident: type the hour and minutes, then pick AM or PM.
/// A dialog on wider windows, a sheet from the bottom on phones.
class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.initial, this.latest});

  final TimeOfDay initial;

  /// The latest time allowed, when the date is today.
  final TimeOfDay? latest;

  static Future<TimeOfDay?> show(
    BuildContext context, {
    required TimeOfDay initial,
    TimeOfDay? latest,
  }) {
    final Widget sheet = _TimeSheet(initial: initial, latest: latest);
    if (AppBreakpoints.isWide(context)) {
      return showDialog<TimeOfDay>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: AppColors.pureWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: sheet,
          ),
        ),
      );
    }
    return showModalBottomSheet<TimeOfDay>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => sheet,
    );
  }

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late final TextEditingController _hour;
  late final TextEditingController _minute;
  late bool _isPm;
  final FocusNode _minuteFocus = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    final int h12 = widget.initial.hourOfPeriod == 0 ? 12 : widget.initial.hourOfPeriod;
    _hour = TextEditingController(text: '$h12');
    _minute = TextEditingController(text: widget.initial.minute.toString().padLeft(2, '0'));
    _isPm = widget.initial.period == DayPeriod.pm;
  }

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    _minuteFocus.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  void _hourTyped(String v) {
    _clearError();
    final int? h = int.tryParse(v);
    // Jump to the minutes once the hour cannot get any longer.
    if (v.length == 2 || (h != null && h > 1)) {
      _minuteFocus.requestFocus();
      _minute.selection = TextSelection(baseOffset: 0, extentOffset: _minute.text.length);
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
    final TimeOfDay time = TimeOfDay(hour: (h % 12) + (_isPm ? 12 : 0), minute: m);
    final TimeOfDay? latest = widget.latest;
    if (latest != null &&
        time.hour * 60 + time.minute > latest.hour * 60 + latest.minute) {
      setState(() => _error = 'That time is later than now. Choose an earlier time.');
      return;
    }
    Navigator.of(context).pop(time);
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    ValueChanged<String>? onChanged,
    FocusNode? focusNode,
    TextInputAction action = TextInputAction.next,
  }) {
    return SizedBox(
      width: 76,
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
        onChanged: (v) {
          _clearError();
          onChanged?.call(v);
        },
        onSubmitted: (_) {
          if (action == TextInputAction.done) _done();
        },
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Time of the incident', style: AppTextStyles.title.copyWith(color: AppColors.textDark)),
            const SizedBox(height: 4),
            Text(
              'Type the hour and minutes, then choose AM or PM.',
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _numberField(controller: _hour, label: 'Hour', onChanged: _hourTyped),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(':', style: AppTextStyles.heading.copyWith(color: AppColors.textDark)),
                    ),
                    _numberField(
                      controller: _minute,
                      label: 'Minute',
                      focusNode: _minuteFocus,
                      action: TextInputAction.done,
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TypeChip(
                      label: 'AM',
                      selected: !_isPm,
                      hasError: false,
                      onTap: () => setState(() {
                        _isPm = false;
                        _error = null;
                      }),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _TypeChip(
                      label: 'PM',
                      selected: _isPm,
                      hasError: false,
                      onTap: () => setState(() {
                        _isPm = true;
                        _error = null;
                      }),
                    ),
                  ],
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.small.copyWith(color: AppColors.burgundy),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(onPressed: _done, child: const Text('Done')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
