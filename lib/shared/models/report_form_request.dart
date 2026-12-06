/// What the report form (Slot 2) should open with, given as the arguments
/// of AppRoutes.reportForm. No arguments means a new, empty report.
class ReportFormRequest {
  const ReportFormRequest({this.draftId, this.category});

  /// A saved draft to continue (Continue Your Draft, the Drafts section).
  final String? draftId;

  /// A crime category to select already, which the user can still change
  /// (Start a Report at the end of the Reporting Guide, Final Paper
  /// 2.3.4.2). For example "E-wallet / payment scam".
  final String? category;

  @override
  bool operator ==(Object other) =>
      other is ReportFormRequest &&
      other.draftId == draftId &&
      other.category == category;

  @override
  int get hashCode => Object.hash(draftId, category);

  @override
  String toString() =>
      'ReportFormRequest(draftId: $draftId, category: $category)';
}
