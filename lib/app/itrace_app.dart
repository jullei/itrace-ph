import 'package:flutter/material.dart';

import '../shared/constants/app_constants.dart';
import 'app_router.dart';
import 'app_routes.dart';
import 'app_theme.dart';

/// Root widget: connects the theme and the navigation.
class ITraceApp extends StatelessWidget {
  const ITraceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
