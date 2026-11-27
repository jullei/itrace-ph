/// How one field of two reports compares, from Figma 6.2.
enum ComparisonVerdict {
  match('Match', isMatch: true),
  close('Close', isMatch: true),
  partial('Partial'),
  similar('Similar'),
  different('Different');

  const ComparisonVerdict(this.label, {this.isMatch = false});

  final String label;

  /// Counted as a match and highlighted. Figma counts "Close" too: Account,
  /// Link and Date make "3 of 6 fields match".
  final bool isMatch;
}
