import '../../shared/models/report_status.dart';

class EvidenceSent {
  const EvidenceSent({
    required this.reference,
    required this.fileCount,
    this.newStatus,
  });
  final String reference;
  final int fileCount;
  final ReportStatus? newStatus;
}
