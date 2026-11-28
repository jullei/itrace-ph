import '../models/incident_details.dart';
import '../models/incident_record.dart';
import '../models/progress_event.dart';
import '../models/sample_incident_details.dart';
import '../models/sample_incident_records.dart';
import '../models/sample_progress_events.dart';

/// Where incident records, their details and progress come from (Figma
/// 5.6-5.10).
///
/// Controllers only see this interface; a backend version can replace
/// [incidentRecordSource] later.
abstract interface class IncidentRecordSource {
  /// All records, newest first.
  List<IncidentRecord> get records;

  /// The record with [incidentNumber], or null if there is none.
  IncidentRecord? find(String incidentNumber);

  /// The management details of [incidentNumber], or null.
  IncidentDetails? findDetails(String incidentNumber);

  /// The progress events of [incidentNumber], newest first, or null.
  List<ProgressEvent>? findEvents(String incidentNumber);
}

/// Reads the static sample records. No network, no storage.
class SampleIncidentRecordSource implements IncidentRecordSource {
  const SampleIncidentRecordSource();

  @override
  List<IncidentRecord> get records => sampleIncidentRecords;

  @override
  IncidentRecord? find(String incidentNumber) {
    for (final IncidentRecord record in sampleIncidentRecords) {
      if (record.incidentNumber == incidentNumber) return record;
    }
    return null;
  }

  @override
  IncidentDetails? findDetails(String incidentNumber) =>
      sampleIncidentDetails[incidentNumber];

  @override
  List<ProgressEvent>? findEvents(String incidentNumber) =>
      sampleProgressEvents[incidentNumber];
}

/// The source the app uses. Replace this one line to use a backend.
const IncidentRecordSource incidentRecordSource = SampleIncidentRecordSource();
