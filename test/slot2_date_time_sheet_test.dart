import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_theme.dart';
import 'package:itraceph/slot2_incident_reporting/views/widgets/date_time_sheet.dart';

/// "Now" in these tests: Tuesday, Dec 8, 2026, 2:00 PM.
final DateTime now = DateTime(2026, 12, 8, 14);

/// What the form held before: Friday, Mar 6, 2026, 4:09 PM.
final DateTime march6 = DateTime(2026, 3, 6, 16, 9);

Finder day(int number) => find.byKey(ValueKey<String>('day-$number'));
Finder menu(String name) => find.byKey(ValueKey<String>(name));

/// Shows the picker alone. Returns the list that Done adds to.
Future<List<DateTime>> pumpPicker(
  WidgetTester tester, {
  DateTime? initial,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final List<DateTime> done = [];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: IncidentDateTimePicker(
              initial: initial,
              now: now,
              onDone: done.add,
            ),
          ),
        ),
      ),
    ),
  );
  return done;
}

/// Opens the menu called [name] and picks [choice].
Future<void> choose(WidgetTester tester, String name, String choice) async {
  await tester.tap(menu(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(choice).last);
  await tester.pumpAndSettle();
}

void main() {
  group('Rules', () {
    final IncidentDateRules rules = IncidentDateRules(now);

    test('The calendar covers the last five years, up to today', () {
      expect(rules.first, DateTime(2021));
      expect(rules.last, DateTime(2026, 12, 8));
      expect(rules.allows(DateTime(2026, 12, 8)), isTrue);
      expect(rules.allows(DateTime(2026, 12, 9)), isFalse);
      expect(rules.allows(DateTime(2021)), isTrue);
      expect(rules.allows(DateTime(2020, 12, 31)), isFalse);
      expect(rules.years, [2026, 2025, 2024, 2023, 2022, 2021]);
    });

    test('This year stops at this month', () {
      final IncidentDateRules inMarch = IncidentDateRules(march6);
      expect(inMarch.monthsOf(2026), [1, 2, 3]);
      expect(inMarch.monthsOf(2025), hasLength(12));
      expect(inMarch.hasNext(2026, 3), isFalse);
      expect(inMarch.hasNext(2026, 2), isTrue);
      expect(inMarch.hasNext(2025, 12), isTrue);
      expect(inMarch.clampMonth(2026, 9), (2026, 3));
    });

    test('The first and last months have no way past them', () {
      expect(rules.hasPrevious(2021, 1), isFalse);
      expect(rules.hasPrevious(2021, 2), isTrue);
      expect(rules.hasNext(2026, 12), isFalse);
      expect(rules.clampMonth(2020, 5), (2021, 1));
      expect(rules.clampMonth(2027, 1), (2026, 12));
      expect(rules.clampMonth(2024, 7), (2024, 7));
    });

    test('Weeks start on Sunday', () {
      // Mar 1, 2026 is a Sunday; Dec 1, 2026 is a Tuesday.
      expect(IncidentDateRules.leadingBlanks(2026, 3), 0);
      expect(IncidentDateRules.leadingBlanks(2026, 12), 2);
      expect(IncidentDateRules.daysIn(2026, 3), 31);
      expect(IncidentDateRules.daysIn(2026, 2), 28);
      expect(IncidentDateRules.daysIn(2024, 2), 29);
    });

    test('Hour, minute and AM or PM give the time of day', () {
      final DateTime nov21 = DateTime(2026, 11, 21);
      DateTime at(int hour, int minute, {required bool isPm}) =>
          IncidentDateRules.moment(
            day: nov21,
            hour: hour,
            minute: minute,
            isPm: isPm,
          );
      expect(at(8, 15, isPm: true), DateTime(2026, 11, 21, 20, 15));
      expect(at(12, 0, isPm: false), DateTime(2026, 11, 21));
      expect(at(12, 30, isPm: true), DateTime(2026, 11, 21, 12, 30));
      expect(at(1, 5, isPm: false), DateTime(2026, 11, 21, 1, 5));
    });

    test('A time later than now is saved as now', () {
      final DateTime rightNow = DateTime(2026, 12, 8, 14, 0, 45);
      final DateTime today = DateTime(2026, 12, 8);
      expect(
        IncidentDateRules.resolve(
          day: today,
          hour: 5,
          minute: 30,
          isPm: true,
          now: rightNow,
        ),
        DateTime(2026, 12, 8, 14),
      );
      expect(
        IncidentDateRules.resolve(
          day: today,
          hour: 9,
          minute: 30,
          isPm: false,
          now: rightNow,
        ),
        DateTime(2026, 12, 8, 9, 30),
      );
    });
  });

  group('Picker', () {
    testWidgets('Opens on what the form holds, written the same way', (
      tester,
    ) async {
      await pumpPicker(tester, initial: march6);
      expect(find.text('Date and time'), findsOneWidget);
      expect(find.text('Mar 6, 2026 · 4:09 PM'), findsOneWidget);
      // The month and year menus, then hour, minute and AM or PM.
      for (final String shown in ['Mar', '2026', '04', '09', 'PM']) {
        expect(find.text(shown), findsOneWidget, reason: shown);
      }
      // Sunday first, and every day of March.
      for (final String weekday in ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']) {
        expect(find.text(weekday), findsOneWidget, reason: weekday);
      }
      for (int number = 1; number <= 31; number++) {
        expect(day(number), findsOneWidget, reason: '$number');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('With nothing picked yet it opens on now', (tester) async {
      await pumpPicker(tester);
      expect(find.text('Dec 8, 2026 · 2:00 PM'), findsOneWidget);
    });

    testWidgets('Tapping a day picks it; Done gives it with the time', (
      tester,
    ) async {
      final List<DateTime> done = await pumpPicker(tester, initial: march6);
      await tester.tap(day(10));
      await tester.pump();
      expect(find.text('Mar 10, 2026 · 4:09 PM'), findsOneWidget);

      await tester.tap(find.text('Done'));
      expect(done, [DateTime(2026, 3, 10, 16, 9)]);
    });

    testWidgets('The arrows change the month, not the day picked', (
      tester,
    ) async {
      await pumpPicker(tester, initial: march6);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      expect(find.text('Apr'), findsOneWidget);
      expect(find.text('Mar 6, 2026 · 4:09 PM'), findsOneWidget);
      // April has 30 days.
      expect(day(30), findsOneWidget);
      expect(day(31), findsNothing);

      await tester.tap(day(15));
      await tester.pump();
      expect(find.text('Apr 15, 2026 · 4:09 PM'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous month'));
      await tester.pump();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pump();
      expect(find.text('Feb'), findsOneWidget);
    });

    testWidgets('No month after this one and no day after today', (
      tester,
    ) async {
      await pumpPicker(tester);
      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      expect(find.text('Dec'), findsOneWidget);

      // Dec 20 has not come yet.
      await tester.tap(day(20));
      await tester.pump();
      expect(find.text('Dec 8, 2026 · 2:00 PM'), findsOneWidget);

      await tester.tap(day(7));
      await tester.pump();
      expect(find.text('Dec 7, 2026 · 2:00 PM'), findsOneWidget);
    });

    testWidgets('Hour, minute and AM or PM are menus', (tester) async {
      final List<DateTime> done = await pumpPicker(tester, initial: march6);
      await choose(tester, 'hour', '05');
      expect(find.text('Mar 6, 2026 · 5:09 PM'), findsOneWidget);
      await choose(tester, 'minute', '08');
      expect(find.text('Mar 6, 2026 · 5:08 PM'), findsOneWidget);
      await choose(tester, 'period', 'AM');
      expect(find.text('Mar 6, 2026 · 5:08 AM'), findsOneWidget);

      await tester.tap(find.text('Done'));
      expect(done, [DateTime(2026, 3, 6, 5, 8)]);
    });

    testWidgets('A time later than now is saved as now, and it says so', (
      tester,
    ) async {
      const String note =
          'This is later than now, so the current time will be used.';
      final List<DateTime> done = await pumpPicker(tester);
      expect(find.text(note), findsNothing);

      await choose(tester, 'hour', '05');
      expect(find.text('Dec 8, 2026 · 5:00 PM'), findsOneWidget);
      expect(find.text(note), findsOneWidget);

      await tester.tap(find.text('Done'));
      expect(done, [DateTime(2026, 12, 8, 14)]);
    });
  });
}
