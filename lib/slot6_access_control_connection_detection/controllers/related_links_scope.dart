import 'package:flutter/widgets.dart';

import 'related_links_session.dart';

/// Shares one RelatedLinksSession with every page below it.
///
/// ITraceApp places it around the navigator, so all screens get the same
/// session. It does not own the session: whoever creates it disposes it.
class RelatedLinksScope extends InheritedWidget {
  const RelatedLinksScope({
    super.key,
    required this.session,
    required super.child,
  });

  final RelatedLinksSession session;

  /// The shared session, or null when there is no scope above [context].
  ///
  /// Call it from didChangeDependencies or build, not initState.
  static RelatedLinksSession? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RelatedLinksScope>()?.session;

  @override
  bool updateShouldNotify(RelatedLinksScope oldWidget) =>
      session != oldWidget.session;
}
