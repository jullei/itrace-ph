class OutcomeData {
  const OutcomeData({
    required this.title,
    required this.reference,
    required this.category,
    required this.submittedAt,
    required this.resolvedAt,
    this.message,
  });
  final String title, reference, category;
  final DateTime submittedAt, resolvedAt;
  final String? message;
}
