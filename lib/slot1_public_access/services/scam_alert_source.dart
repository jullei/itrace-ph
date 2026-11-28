import '../models/sample_scam_alerts.dart';
import '../models/scam_alert.dart';

/// Where the public scam alerts come from.
///
/// Controllers only see this interface; a backend version can replace
/// [scamAlertSource] later.
abstract interface class ScamAlertSource {
  /// All alerts, newest first.
  List<ScamAlert> get alerts;
}

/// Reads the static sample alerts. No network, no storage.
class SampleScamAlertSource implements ScamAlertSource {
  const SampleScamAlertSource();

  @override
  List<ScamAlert> get alerts => sampleScamAlerts;
}

/// The source the app uses. Replace this one line to use a backend.
const ScamAlertSource scamAlertSource = SampleScamAlertSource();
