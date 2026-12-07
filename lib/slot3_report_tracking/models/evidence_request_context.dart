import 'information_request.dart';

class EvidenceRequestContext {
  const EvidenceRequestContext({
    required this.reference,
    required this.request,
  });
  final String reference;
  final InformationRequest request;
}
