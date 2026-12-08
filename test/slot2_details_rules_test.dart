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
    test('Not picked: asks when it happened', () {
      expect(c.validateDetails()['incidentAt'], 'Tell us when it happened.');
    });

    test('A past date and time is accepted and sent in UTC', () {
      c.incidentAt = DateTime(2026, 11, 21, 20, 15);
      expect(c.validateDetails().containsKey('incidentAt'), isFalse);
      expect(
        c.toJson()['incidentAt'],
        DateTime(2026, 11, 21, 20, 15).toUtc().toIso8601String(),
      );
    });

    test('A future date is not allowed', () {
      c.incidentAt = DateTime.now().add(const Duration(days: 2));
      expect(
        c.validateDetails()['incidentAt'],
        'The date cannot be in the future.',
      );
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
        'A mobile number has 11 digits, like 0917 000 0000.',
      );
    });
  });
}
