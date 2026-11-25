import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/page_top_bar.dart';
import '../controllers/scam_alerts_controller.dart';
import '../models/scam_alert_filter.dart';
import 'widgets/alert_filter_chip.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/scam_alert_card.dart';

/// Figma 1.3 Explore · Scam Alerts.
class ScamAlertsView extends StatefulWidget {
  const ScamAlertsView({super.key});

  @override
  State<ScamAlertsView> createState() => _ScamAlertsViewState();
}

class _ScamAlertsViewState extends State<ScamAlertsView> {
  static const SizedBox _gap = SizedBox(height: 12.66);

  late final ScamAlertsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScamAlertsController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PublicBottomNav(
        selectedTab: PublicNavTab.explore,
        onHome: _controller.goHome,
        onGuide: _controller.openGuide,
        onLogIn: _controller.logIn,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.screenPadding,
            8.44,
            AppConstants.screenPadding,
            16.88,
          ),
          // Rebuilds the chips and cards when the filter changes.
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageTopBar(title: 'Scam Alerts', onBack: _controller.goBack),
                _gap,
                _buildFilterChips(),
                for (final alert in _controller.visibleAlerts) ...[
                  _gap,
                  ScamAlertCard(alert: alert),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    // Scrolls sideways only if the chips do not fit.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6.33,
        children: [
          for (final filter in ScamAlertFilter.values)
            AlertFilterChip(
              label: filter.label,
              isSelected: filter == _controller.selectedFilter,
              onTap: () => _controller.selectFilter(filter),
            ),
        ],
      ),
    );
  }
}
