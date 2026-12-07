/// Whether a report can be added to the case being viewed.
enum AddableState {
  /// A Verified report of the officer's city that is in no case yet.
  add,

  /// Already in this case.
  inCase,

  /// Another city's report, or one that is already in another case.
  unavailable,
}

/// One row of Add Report: a Verified report that may join a case.
class AddableReport {
  const AddableReport({
    required this.reference,
    required this.city,
    required this.dateLabel,
    required this.state,
    this.title,
    this.otherCaseNumber,
  });

  final String reference;

  /// Null for another city's report: its title is not shown.
  final String? title;
  final String city;
  final String dateLabel;
  final AddableState state;

  /// The case an unavailable report is already in, when that is the reason.
  final String? otherCaseNumber;

  /// Why a row cannot be added, or null when it can.
  String? get reason => switch (state) {
    AddableState.add => null,
    AddableState.inCase => 'Already in this case',
    AddableState.unavailable =>
      otherCaseNumber != null
          ? 'Already in $otherCaseNumber'
          : 'Handled by $city',
  };
}
