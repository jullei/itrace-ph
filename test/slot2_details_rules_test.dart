import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/slot2_incident_reporting/controllers/report_flow_controller.dart';
import 'package:itraceph/slot2_incident_reporting/models/report_form_models.dart';
import 'package:itraceph/slot2_incident_reporting/services/evidence_picker.dart';

/// Never opens a camera or file picker; these tests only check the rules.
class _NoPicker implements EvidencePicker {
  @override
  Future<List<PickedEvidence>> takePhoto() async => const [];

  @override
  Future<List<PickedEvidence>> choosePhotos() async => const [];

  @override
  Future<List<PickedEvidence>> choosePdfs() async => const [];
}

void main() {
  late ReportFlowController c;

  setUp(() => c = ReportFlowController(picker: _NoPicker()));
  tearDown(() => c.dispose());

  group('Date and time of the incident', () {
    test('Neither picked: asks when it happened', () {
      expect(c.validateDetails()['incidentAt'], 'Tell us when it happened.');
      expect(c.incidentAt, isNull);
    });

    test('Only the date: asks for the time', () {
      c.setIncidentDate(DateTime(2026, 11, 21));
      expect(
        c.validateDetails()['incidentAt'],
        'Choose the time it happened.',
      );
      expect(c.incidentAt, isNull);
    });

    test('Only the time: asks for the date', () {
      c.setIncidentTime(const TimeOfDay(hour: 20, minute: 15));
      expect(
        c.validateDetails()['incidentAt'],
        'Choose the date it happened.',
      );
      expect(c.incidentAt, isNull);
    });

    test('Both: one moment, sent in UTC', () {
      c.setIncidentDate(DateTime(2026, 11, 21, 9, 30));
      c.setIncidentTime(const TimeOfDay(hour: 20, minute: 15));
      expect(c.incidentAt, DateTime(2026, 11, 21, 20, 15));
      expect(c.validateDetails().containsKey('incidentAt'), isFalse);
      expect(
        c.toJson()['incidentAt'],
        DateTime(2026, 11, 21, 20, 15).toUtc().toIso8601String(),
      );
    });

    test('Changing the date keeps the time', () {
      c.setIncidentTime(const TimeOfDay(hour: 8, minute: 5));
      c.setIncidentDate(DateTime(2026, 11, 21));
      c.setIncidentDate(DateTime(2026, 11, 20));
      expect(c.incidentAt, DateTime(2026, 11, 20, 8, 5));
    });

    test('Later than now today is not allowed', () {
      final DateTime later = DateTime.now().add(const Duration(hours: 2));
      // Skip near midnight, when two hours from now is tomorrow.
      if (!DateUtils.isSameDay(later, DateTime.now())) return;
      c.setIncidentDate(later);
      c.setIncidentTime(TimeOfDay.fromDateTime(later));
      expect(
        c.validateDetails()['incidentAt'],
        'The time cannot be later than now.',
      );
    });

    test('A future date is not allowed', () {
      c.setIncidentDate(DateTime.now().add(const Duration(days: 2)));
      c.setIncidentTime(const TimeOfDay(hour: 9, minute: 0));
      expect(
        c.validateDetails()['incidentAt'],
        'The date cannot be in the future.',
      );
    });

    test('Picking clears the error shown', () {
      c.fieldErrors['incidentAt'] = 'Tell us when it happened.';
      c.setIncidentDate(DateTime(2026, 11, 21));
      expect(c.fieldErrors.containsKey('incidentAt'), isFalse);
    });
  });

  group('Scammer contact no.', () {
    test('Empty is fine; it is optional', () {
      expect(c.validateDetails().containsKey('suspectContact'), isFalse);
    });

    test('+63 and 0 forms are saved the same way', () {
      for (final String typed in [
        '+63 917 123 4567',
        '0917 123 4567',
        '0917-123-4567',
        '917 123 4567',
      ]) {
        c.contact.text = typed;
        expect(
          c.validateDetails().containsKey('suspectContact'),
          isFalse,
          reason: typed,
        );
        expect(c.toJson()['suspectContact'], '09171234567', reason: typed);
      }
    });

    test('A landline keeps its area code', () {
      c.contact.text = '(02) 8123 4567';
      expect(c.validateDetails().containsKey('suspectContact'), isFalse);
      expect(c.toJson()['suspectContact'], '0281234567');
    });

    test('A short mobile number is caught before sending', () {
      c.contact.text = '0917 123 456';
      expect(
        c.validateDetails()['suspectContact'],
        'A mobile number has 11 digits, like 0917 123 4567.',
      );
    });
  });
}
