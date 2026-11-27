/// How likely a suggested report is related, from most to least likely.
enum MatchConfidence {
  high('High'),
  medium('Medium'),
  low('Low');

  const MatchConfidence(this.label);

  final String label;
}
