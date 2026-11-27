import 'package:flutter/widgets.dart';

import '../controllers/related_links_scope.dart';
import '../controllers/related_links_session.dart';

/// Finds the session for a Slot 6 screen.
///
/// The app's shared session comes from RelatedLinksScope. Only when there is
/// no scope (in some tests) does the screen get a private session, which
/// [disposeOwnSession] disposes. The shared session is never disposed here.
mixin RelatedLinksSessionHolder<T extends StatefulWidget> on State<T> {
  RelatedLinksSession? _ownSession;

  /// Call from didChangeDependencies, not initState.
  RelatedLinksSession findSession() =>
      RelatedLinksScope.maybeOf(context) ??
      (_ownSession ??= RelatedLinksSession());

  /// Call from dispose.
  void disposeOwnSession() {
    _ownSession?.dispose();
    _ownSession = null;
  }
}
