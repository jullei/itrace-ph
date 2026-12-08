import 'package:flutter/material.dart';

import '../shared/constants/app_constants.dart';
import '../shared/session/personnel_session.dart';
import '../shared/session/personnel_session_scope.dart';
import '../slot6_access_control_connection_detection/controllers/related_links_scope.dart';
import '../slot6_access_control_connection_detection/controllers/related_links_session.dart';
import 'app_navigator.dart';
import 'app_router.dart';
import 'app_routes.dart';
import 'app_theme.dart';

/// Root widget: connects the theme and the navigation.
class ITraceApp extends StatefulWidget {
  const ITraceApp({super.key});

  @override
  State<ITraceApp> createState() => _ITraceAppState();
}

class _ITraceAppState extends State<ITraceApp> {
  /// Related-incident choices for as long as the app runs. Never saved.
  final RelatedLinksSession _relatedLinks = RelatedLinksSession();

  /// Who is signed in as personnel. Never saved.
  final PersonnelSession _personnel = PersonnelSession();

  @override
  void dispose() {
    _relatedLinks.dispose();
    _personnel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash, 
      onGenerateRoute: AppRouter.onGenerateRoute,
      // Above the navigator, so every page shares the same sessions.
      builder: (context, child) => PersonnelSessionScope(
        session: _personnel,
        child: RelatedLinksScope(session: _relatedLinks, child: child!),
      ),
    );
  }
}
