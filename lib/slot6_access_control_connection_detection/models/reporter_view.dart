/// What an officer may know about the person who reported.
sealed class ReporterView {
  const ReporterView();
}

/// A reporter shown to the officer's role (Figma 6.7).
final class VisibleReporter extends ReporterView {
  const VisibleReporter({required this.name, required this.phone});

  final String name;

  /// As the source gives it, for example partly masked: "+63 917 ••• 4821".
  final String phone;
}

/// A reporter hidden from this officer: another city's report (hi-fi 5.11).
///
/// It has no name, ID, phone or email on purpose: there is nothing to hide
/// in the screen, so nothing can leak from it.
final class HiddenReporter extends ReporterView {
  const HiddenReporter();
}
