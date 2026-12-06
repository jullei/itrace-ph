import 'package:flutter/material.dart';

import '../../app/app_routes.dart';

/// TEMPORARY stand-in for the Reporting User dashboard until Slot 4 builds it.
/// It only gives Slot 2 an entry point to the Report an Incident flow.
/// Slot 4: replace this page in app_router.dart with the real dashboard and
/// link its "Report an incident" button to AppRoutes.reportIncident.
class TemporaryReportingHome extends StatelessWidget {
  const TemporaryReportingHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reporting User Dashboard')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Slot 4 dashboard is not built yet.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.reportIncident),
              child: const Text('Report an incident'),
            ),
          ],
        ),
      ),
    );
  }
}
