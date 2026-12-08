import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/app_button.dart';
import '../../models/report_form_models.dart';
import 'flow_widgets.dart';

/// Opens the sheet where the date and the time of the incident are picked
/// together. Returns the chosen moment, or null when the sheet was closed.
Future<DateTime?> showIncidentDateTimeSheet(
  BuildContext context, {
  required DateTime? initial,
}) {
  return showFlowSheet<DateTime>(
    context,
    // Flexible: on a short screen the picker scrolls inside the sheet.
    Flexible(
      child: Builder(
        builder: (sheet) => IncidentDateTimePicker(
          initial: initial,
          onDone: (DateTime picked) => Navigator.of(sheet).pop(picked),
        ),
      ),
    ),
  );
}

/// What the incident's date and time may be: from the first day of the year
/// five years back, up to this minute ("cannot be in the future").
class IncidentDateRules {
  IncidentDateRules(DateTime now)
    : first = DateTime(now.year - 5),
      last = DateTime(now.year, now.month, now.day);

  /// The earliest day on the calendar.
  final DateTime first;

  /// Today, the latest day.
  final DateTime last;

  bool allows(DateTime day) => !day.isBefore(first) && !day.isAfter(last);

  /// The years to choose from, newest first.
  List<int> get years => [for (int y = last.year; y >= first.year; y--) y];

  /// The months of [year] to choose from: up to this month in this year.
  List<int> monthsOf(int year) => [
    for (int m = 1; m <= (year == last.year ? last.month : 12); m++) m,
  ];

  bool hasPrevious(int year, int month) => year > first.year || month > 1;

  bool hasNext(int year, int month) =>
      year < last.year || (year == last.year && month < last.month);

  /// [year] and [month] moved inside the range.
  (int, int) clampMonth(int year, int month) {
    if (year < first.year) return (first.year, 1);
    if (year > last.year || (year == last.year && month > last.month)) {
      return (last.year, last.month);
    }
    return (year, month);
  }

  static int daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

  /// Empty boxes before day 1. The week starts on Sunday.
  static int leadingBlanks(int year, int month) =>
      DateTime(year, month, 1).weekday % 7;

  /// [day] at [hour] (1 to 12), [minute] and AM or PM.
  static DateTime moment({
    required DateTime day,
    required int hour,
    required int minute,
    required bool isPm,
  }) => DateTime(
    day.year,
    day.month,
    day.day,
    hour % 12 + (isPm ? 12 : 0),
    minute,
  );

  /// The moment to save: a time later than [now] becomes [now].
  static DateTime resolve({
    required DateTime day,
    required int hour,
    required int minute,
    required bool isPm,
    required DateTime now,
  }) {
    final DateTime picked = moment(
      day: day,
      hour: hour,
      minute: minute,
      isPm: isPm,
    );
    return picked.isAfter(now)
        ? DateTime(now.year, now.month, now.day, now.hour, now.minute)
        : picked;
  }
}

/// The calendar and the time in one place: month and year menus over the
/// days, then hour, minute and AM or PM. Done gives the choice to [onDone].
class IncidentDateTimePicker extends StatefulWidget {
  const IncidentDateTimePicker({
    super.key,
    required this.initial,
    required this.onDone,
    this.now,
  });

  /// What the form holds. Null when nothing was picked yet: the picker then
  /// starts at the present moment.
  final DateTime? initial;

  final ValueChanged<DateTime> onDone;

  /// The present moment. Only tests give one.
  final DateTime? now;

  @override
  State<IncidentDateTimePicker> createState() => _IncidentDateTimePickerState();
}

class _IncidentDateTimePickerState extends State<IncidentDateTimePicker> {
  static const List<String> _weekdays = [
    'Su',
    'Mo',
    'Tu',
    'We',
    'Th',
    'Fr',
    'Sa',
  ];

  /// Read each time, so a sheet left open still knows the present moment.
  DateTime get _now => widget.now ?? DateTime.now();

  /// The days on offer, fixed when the sheet opens.
  late final IncidentDateRules _rules = IncidentDateRules(_now);

  /// The chosen day, at midnight.
  late DateTime _day;

  /// The month on show. It can differ from the chosen day's month.
  late int _year;
  late int _month;

  /// 1 to 12.
  late int _hour;
  late int _minute;
  late bool _isPm;

  @override
  void initState() {
    super.initState();
    final DateTime now = _now;
    DateTime start = widget.initial ?? now;
    if (start.isAfter(now)) start = now;
    if (start.isBefore(_rules.first)) start = _rules.first;
    _day = DateTime(start.year, start.month, start.day);
    _year = start.year;
    _month = start.month;
    _hour = start.hour % 12 == 0 ? 12 : start.hour % 12;
    _minute = start.minute;
    _isPm = start.hour >= 12;
  }

  void _showMonth(int year, int month) {
    final (int y, int m) = _rules.clampMonth(year, month);
    setState(() {
      _year = y;
      _month = m;
    });
  }

  void _previousMonth() {
    if (_month == 1) {
      _showMonth(_year - 1, 12);
    } else {
      _showMonth(_year, _month - 1);
    }
  }

  void _nextMonth() {
    if (_month == 12) {
      _showMonth(_year + 1, 1);
    } else {
      _showMonth(_year, _month + 1);
    }
  }

  void _done() => widget.onDone(
    IncidentDateRules.resolve(
      day: _day,
      hour: _hour,
      minute: _minute,
      isPm: _isPm,
      now: _now,
    ),
  );

  static String _twoDigits(int number) => number.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final DateTime picked = IncidentDateRules.moment(
      day: _day,
      hour: _hour,
      minute: _minute,
      isPm: _isPm,
    );

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          // On a wide window the calendar keeps a phone's width.
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Date and time',
                style: AppTextStyles.title.copyWith(color: AppColors.textDark),
              ),
              const SizedBox(height: 4),
              // The choice so far, written the way the form shows it.
              Text(
                ReportDates.dateTime(picked),
                style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildMonthRow(),
              const SizedBox(height: AppSpacing.sm),
              _buildWeekdays(),
              const SizedBox(height: AppSpacing.xxs),
              _buildDays(),
              const SizedBox(height: AppSpacing.xs),
              _buildTimeRow(),
              if (picked.isAfter(_now)) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'This is later than now, so the current time will be used.',
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.burgundy,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppButton(label: 'Done', onPressed: _done),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthRow() {
    return Row(
      children: [
        _ArrowButton(
          icon: Icons.chevron_left,
          label: 'Previous month',
          onTap: _rules.hasPrevious(_year, _month) ? _previousMonth : null,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _PickerMenu<int>(
            label: 'Month',
            value: _month,
            items: {
              for (final int m in _rules.monthsOf(_year))
                m: ReportDates.monthName(m),
            },
            onChanged: (int month) => _showMonth(_year, month),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _PickerMenu<int>(
            label: 'Year',
            value: _year,
            items: {for (final int y in _rules.years) y: '$y'},
            onChanged: (int year) => _showMonth(year, _month),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _ArrowButton(
          icon: Icons.chevron_right,
          label: 'Next month',
          onTap: _rules.hasNext(_year, _month) ? _nextMonth : null,
        ),
      ],
    );
  }

  /// Su to Sa. Not read aloud: each day says its full date.
  Widget _buildWeekdays() {
    return ExcludeSemantics(
      child: Row(
        children: [
          for (final String weekday in _weekdays)
            Expanded(
              child: Text(
                weekday,
                textAlign: TextAlign.center,
                style: AppTextStyles.smallStrong.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Always six weeks tall, so the sheet does not jump between months.
  Widget _buildDays() {
    final int blanks = IncidentDateRules.leadingBlanks(_year, _month);
    final int count = IncidentDateRules.daysIn(_year, _month);
    return Column(
      children: [
        for (int week = 0; week < 6; week++)
          Row(
            children: [
              for (int weekday = 0; weekday < 7; weekday++)
                Expanded(
                  child: _buildDay(week * 7 + weekday - blanks + 1, count),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDay(int number, int count) {
    if (number < 1 || number > count) {
      return const SizedBox(height: _DayCell.height);
    }
    final DateTime date = DateTime(_year, _month, number);
    return _DayCell(
      key: ValueKey<String>('day-$number'),
      number: number,
      label: ReportDates.date(date),
      isSelected: date == _day,
      isToday: date == _rules.last,
      // A day after today, or before the range, cannot be chosen.
      onTap: _rules.allows(date) ? () => setState(() => _day = date) : null,
    );
  }

  Widget _buildTimeRow() {
    return Row(
      children: [
        Expanded(
          child: _PickerMenu<int>(
            key: const ValueKey<String>('hour'),
            label: 'Hour',
            value: _hour,
            items: {for (int h = 1; h <= 12; h++) h: _twoDigits(h)},
            onChanged: (int hour) => setState(() => _hour = hour),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _PickerMenu<int>(
            key: const ValueKey<String>('minute'),
            label: 'Minute',
            value: _minute,
            items: {for (int m = 0; m < 60; m++) m: _twoDigits(m)},
            onChanged: (int minute) => setState(() => _minute = minute),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _PickerMenu<bool>(
            key: const ValueKey<String>('period'),
            label: 'AM or PM',
            value: _isPm,
            items: const {false: 'AM', true: 'PM'},
            onChanged: (bool isPm) => setState(() => _isPm = isPm),
          ),
        ),
      ],
    );
  }
}

/// One day of the month. The chosen day is a filled Burgundy pill; today
/// has a Burgundy outline; a day that cannot be chosen is grey.
class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.number,
    required this.label,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  static const double height = 40;

  final int number;

  /// Read by screen readers, for example "Mar 6, 2026".
  final String label;
  final bool isSelected;
  final bool isToday;

  /// Null when the day cannot be chosen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onTap != null;
    final Color color = isSelected
        ? AppColors.pureWhite
        : isEnabled
        ? AppColors.textDark
        : AppColors.warmGrey;

    return Semantics(
      button: true,
      enabled: isEnabled,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: isSelected ? AppColors.burgundy : null,
                shape: StadiumBorder(
                  side: isToday && !isSelected
                      ? const BorderSide(
                          color: AppColors.burgundy,
                          width: 1.266,
                        )
                      : BorderSide.none,
                ),
              ),
              child: Center(
                // With very large text the number shrinks to stay inside.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      '$number',
                      style: AppTextStyles.body.copyWith(
                        color: color,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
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

/// The previous and next month buttons, drawn like the form's boxes.
class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;

  /// Null at the first and the last month of the range.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: Container(
            width: 44,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.paleBlush, width: 1.266),
            ),
            child: Icon(
              icon,
              size: 22,
              color: onTap == null ? AppColors.warmGrey : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small menu in the form's box style: white, a Pale Blush outline and the
/// form's text. Used for the month, year, hour, minute and AM or PM.
class _PickerMenu<T> extends StatelessWidget {
  const _PickerMenu({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  /// Read by screen readers, for example "Month".
  final String label;
  final T value;

  /// Value -> shown text.
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.only(left: 12, right: 6),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.paleBlush, width: 1.266),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            // Rows grow with large text instead of clipping it.
            itemHeight: null,
            menuMaxHeight: 320,
            borderRadius: BorderRadius.circular(AppRadii.md),
            dropdownColor: AppColors.pureWhite,
            icon: const Icon(
              Icons.keyboard_arrow_down,
              color: AppColors.textMuted,
            ),
            style: AppTextStyles.input.copyWith(color: AppColors.textDark),
            items: [
              for (final MapEntry<T, String> item in items.entries)
                DropdownMenuItem<T>(value: item.key, child: Text(item.value)),
            ],
            onChanged: (T? chosen) {
              if (chosen != null) onChanged(chosen);
            },
          ),
        ),
      ),
    );
  }
}
