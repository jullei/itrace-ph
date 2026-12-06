import 'evidence_item.dart';

class EvidenceListData {
  const EvidenceListData({
    required this.title,
    required this.reference,
    required this.items,
  });
  final String title, reference;
  final List<EvidenceItem> items;
}
