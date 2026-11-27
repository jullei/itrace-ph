/// What someone did, or tried to do, with a report's evidence.
enum AccessAction { openedFile, viewedReport, blocked }

/// One entry of a report's access log (Figma 6.10).
///
/// In this app the entries are samples: nothing is logged.
class AccessLogEntry {
  const AccessLogEntry({
    required this.actor,
    required this.action,
    required this.at,
    this.fileName,
  });

  /// For example "J. Reyes". Never the reporter's identity.
  final String actor;
  final AccessAction action;
  final DateTime at;

  /// The file opened, for [AccessAction.openedFile].
  final String? fileName;

  /// Whether access was refused.
  bool get isDenied => action == AccessAction.blocked;

  /// For example "J. Reyes opened screenshot-1.png".
  String get description => switch (action) {
    AccessAction.openedFile => '$actor opened ${fileName ?? 'a file'}',
    AccessAction.viewedReport => '$actor viewed the report',
    AccessAction.blocked => '$actor · blocked: not authorized',
  };
}
