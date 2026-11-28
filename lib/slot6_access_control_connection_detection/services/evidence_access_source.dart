import '../models/evidence_access.dart';
import '../models/sample_evidence_access.dart';

/// Where a report's evidence, permissions and access log come from.
///
/// Views and controllers only see this interface. Today it reads sample
/// data; a backend version can replace [evidenceAccessSource] later. Real
/// permission checks, file access and audit logging belong on the server:
/// a refused request would lead to the Access Denied screen (Figma 6.11).
abstract interface class EvidenceAccessSource {
  /// The evidence of the report [reference], or null if there is none.
  EvidenceAccess? find(String reference);

  /// The report shown when none is chosen, as from the dashboard row.
  String get defaultReference;
}

/// Reads the static sample data. No network, no storage.
class SampleEvidenceAccessSource implements EvidenceAccessSource {
  const SampleEvidenceAccessSource({this.clock});

  /// Tells today's date for the sample's "Today" entry.
  final DateTime Function()? clock;

  @override
  EvidenceAccess? find(String reference) {
    final EvidenceAccess sample = sampleEvidenceAccess(
      (clock ?? DateTime.now)(),
    );
    return reference == sample.reportReference ? sample : null;
  }

  @override
  String get defaultReference => defaultEvidenceReference;
}

/// The source the app uses. Replace this one line to use a backend.
const EvidenceAccessSource evidenceAccessSource = SampleEvidenceAccessSource();
