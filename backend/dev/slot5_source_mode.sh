#!/usr/bin/env bash
# DEV ONLY: switch Slot 5 between the Sample sources and the real backend.
#   bash backend/dev/slot5_source_mode.sh http     (use the backend)
#   bash backend/dev/slot5_source_mode.sh sample   (default; commit with this one)
set -euo pipefail
cd "$(dirname "$0")/../../lib/slot5_incident_management/services"
case "${1:-}" in
  http)   from=Sample; to=Http ;;
  sample) from=Http;   to=Sample ;;
  *) echo "usage: bash backend/dev/slot5_source_mode.sh http|sample"; exit 1 ;;
esac
perl -pi -e "s/^(const DashboardSource dashboardSource = )${from}DashboardSource\(\);/\${1}${to}DashboardSource();/" dashboard_source.dart
perl -pi -e "s/^(const IncidentReportSource incidentReportSource = )${from}IncidentReportSource\(\);/\${1}${to}IncidentReportSource();/" incident_report_source.dart
perl -pi -e "s/^(const NotificationSource notificationSource = )${from}NotificationSource\(\);/\${1}${to}NotificationSource();/" notification_source.dart
perl -pi -e "s/^(const ReportActionSource reportActionSource = )${from}ReportActionSource\(\);/\${1}${to}ReportActionSource();/" report_action_source.dart
grep -hn "^const .*Source = " dashboard_source.dart incident_report_source.dart notification_source.dart report_action_source.dart
