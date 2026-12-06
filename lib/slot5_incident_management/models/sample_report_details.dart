import 'evidence_file.dart';
import 'report_details.dart';

/// STATIC SAMPLE DATA copied from Figma, for frontend demonstration only.
///
/// The person and contact details are not real. Figma gives details only for
/// ITP-2026-0124, so the other sample reports have none.
const Map<String, ReportDetails> sampleReportDetails = {
  'ITP-2026-0124': ReportDetails(
    reference: 'ITP-2026-0124',
    incidentTime: 'Nov 21, 2026, 8:15 PM',
    incidentPlace: 'Facebook Marketplace, Quezon City',
    city: 'Quezon City',
    platform: 'Facebook Marketplace',
    amountLost: '4,800',
    reporterEmail: 'gabrielle.lim@email.com',
    reporterPhone: '+63 917 123 4567',
    reporterNote: 'Reporting User · Verified email',
    evidenceLabels: ['Chat screenshot', 'Payment receipt', 'Seller profile'],
    // SAMPLE names only. These files do not exist.
    evidenceFiles: [
      EvidenceFile(
        name: 'Chat_screenshot.png',
        type: 'PNG',
        uploadedLabel: 'Nov 21, 2026',
      ),
      EvidenceFile(
        name: 'Payment_receipt.jpg',
        type: 'JPG',
        uploadedLabel: 'Nov 21, 2026',
      ),
      EvidenceFile(
        name: 'Seller_profile.png',
        type: 'PNG',
        uploadedLabel: 'Nov 21, 2026',
      ),
      EvidenceFile(
        name: 'Transaction_record.pdf',
        type: 'PDF',
        uploadedLabel: 'Nov 21, 2026',
        addedAfterRequest: true,
      ),
    ],
  ),
};
