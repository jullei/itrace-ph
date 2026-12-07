import '../models/incident_details.dart';
import '../models/incident_record.dart';
import '../models/progress_event.dart';
import '../models/sample_incident_details.dart';
import '../models/sample_incident_records.dart';
import '../models/sample_progress_events.dart';
import 'api_client.dart';
import 'incident_report_source.dart';
import 'refreshable.dart';
import 'slot5_json.dart';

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

/// Reads the officer's city records from the backend
/// (GET /api/slot6/incident-records) and each one's history
/// (GET /reports/:id/history). Call [refresh] before reading.
///
/// The loaded data is shared by every instance, so the source can stay
/// `const`. A record whose history cannot be loaded stays in the list
/// without a timeline.
class HttpIncidentRecordSource implements IncidentRecordSource, Refreshable {
  const HttpIncidentRecordSource();

  static List<IncidentRecord> _records = const [];
  static final Map<String, IncidentDetails> _details = {};
  static final Map<String, List<ProgressEvent>> _events = {};

  @override
  List<IncidentRecord> get records => _records;

  @override
  IncidentRecord? find(String incidentNumber) {
    for (final IncidentRecord record in _records) {
      if (record.incidentNumber == incidentNumber) return record;
    }
    return null;
  }

  @override
  IncidentDetails? findDetails(String incidentNumber) =>
      _details[incidentNumber];

  @override
  List<ProgressEvent>? findEvents(String incidentNumber) =>
      _events[incidentNumber];

  @override
  Future<void> refresh() async {
    final Map<String, dynamic> list = await Slot5Api.get(
      '/api/slot6/incident-records',
    );
    final List<IncidentRecord> records = [];
    for (final Object? row in (list['records'] as List? ?? const [])) {
      if (row is! Map<String, dynamic>) continue;
      final IncidentRecord? record = Slot5Json.incidentRecord(row);
      if (record != null) records.add(record);
    }

    // The history call needs the report's database ID, which the Reports
    // source keeps. Load it once if a record's report is not known yet.
    if (records.any(
      (r) => HttpIncidentReportSource.idFor(r.report.reference) == null,
    )) {
      await const HttpIncidentReportSource().refresh();
    }

    final Map<String, List<ProgressEvent>> events = {};
    await Future.wait([
      for (final IncidentRecord record in records)
        () async {
          final String? id = HttpIncidentReportSource.idFor(
            record.report.reference,
          );
          if (id == null) return;
          try {
            final Map<String, dynamic> json = await Slot5Api.get(
              '/reports/$id/history',
            );
            // The backend lists oldest first; the screens want newest first.
            events[record.incidentNumber] = [
              for (final Object? e
                  in (json['events'] as List? ?? const []).reversed)
                if (e is Map<String, dynamic>) Slot5Json.progressEvent(e),
            ];
          } catch (_) {
            // Leave this record without a timeline.
          }
        }(),
    ]);

    _records = records;
    _details
      ..clear()
      ..addAll({
        for (final IncidentRecord r in records)
          r.incidentNumber: Slot5Json.incidentDetails(r.incidentNumber),
      });
    _events
      ..clear()
      ..addAll(events);
  }
}

/// The source the app uses: the backend when the app is run with
/// SLOT5_API_URL (env/supabase.json), the sample otherwise (tests).
const IncidentRecordSource incidentRecordSource =
    bool.hasEnvironment('SLOT5_API_URL')
    ? HttpIncidentRecordSource()
    : SampleIncidentRecordSource();
