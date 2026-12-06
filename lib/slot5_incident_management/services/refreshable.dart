/// A source that loads its data from the backend before it can be read.
///
/// The Sample sources do not implement it: they are ready at once. Call
/// [refreshSource] before reading; it does nothing for sources that are
/// not refreshable.
abstract interface class Refreshable {
  /// Loads the latest data. Throws an AppException with a message that is
  /// safe to show.
  Future<void> refresh();
}

Future<void> refreshSource(Object source) async {
  if (source is Refreshable) await source.refresh();
}
