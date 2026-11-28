import 'package:flutter/widgets.dart';

import 'personnel_session.dart';

/// Shares one PersonnelSession with every page below it.
///
/// ITraceApp places it around the navigator, so all screens see the same
/// session. It does not own the session: whoever creates it disposes it.
class PersonnelSessionScope extends InheritedNotifier<PersonnelSession> {
  const PersonnelSessionScope({
    super.key,
    required PersonnelSession session,
    required super.child,
  }) : super(notifier: session);

  /// The shared session, or null when there is no scope above [context].
  ///
  /// Call it from didChangeDependencies or build, not initState.
  static PersonnelSession? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PersonnelSessionScope>()
      ?.notifier;
}
