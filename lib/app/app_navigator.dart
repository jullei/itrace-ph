import 'package:flutter/material.dart';

/// Lets services (which have no BuildContext) open a full-screen page,
/// like the web camera. Set as `navigatorKey` on the MaterialApp.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
