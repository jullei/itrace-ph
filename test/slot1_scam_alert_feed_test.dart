import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/app/app_routes.dart';
import 'package:itraceph/slot1_public_access/views/widgets/scam_alert_card.dart';

import 'slot1_test_helpers.dart';

void main() {
  testWidgets('Explore no longer lists scam alerts', (tester) async {
    await openRoutes(tester, [AppRoutes.scamAlerts]);

    expect(find.text('Scam Alerts'), findsNothing);
    expect(find.byType(ScamAlertCard), findsNothing);
    expect(find.text('Safety Tips'), findsWidgets);
    expect(find.text('About'), findsWidgets);
  });
}
