import '../models/sample_scam_alerts.dart';
import '../models/scam_alert.dart';

/// Where the public scam alerts come from.
///
/// The live implementation reads only the database's sanitized public RPC.
abstract interface class ScamAlertSource {
  /// Published alerts, newest first.
  Future<List<ScamAlert>> loadAlerts();
}

/// Sample alerts are used only when the app is built without backend config
/// and in tests.
class SampleScamAlertSource implements ScamAlertSource {
  const SampleScamAlertSource();

  @override
  Future<List<ScamAlert>> loadAlerts() async => sampleScamAlerts;
}

/// The source the app uses. [main] replaces this with Supabase in live builds.
ScamAlertSource scamAlertSource = const SampleScamAlertSource();

class ScamAlertLoadFailure implements Exception {
  const ScamAlertLoadFailure();

  String get message =>
      'Unable to load published scam alerts. Check your connection and try again.';
}
