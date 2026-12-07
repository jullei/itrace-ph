/// What a Slot 3 page tells the page below it when it closes.
enum TrackingResult {
  /// The Status Timeline withdrew the report. My Reports shows a message.
  withdrawn,

  /// Add More Evidence sent the information. The timeline reloads.
  evidenceSent,
}
