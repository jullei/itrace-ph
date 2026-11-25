# iTrace PH

Incident Tracking and Reporting System, built with Flutter, Dart and Firebase.

Firebase is not connected yet.

## Run the app

```sh
flutter pub get
flutter run -d chrome
```

## Check your work

```sh
flutter analyze
flutter test
```

## Folder structure (`lib/`)

| Folder | Contents |
|---|---|
| `app/` | App setup, routes and theme |
| `shared/` | Constants, models, utilities and widgets used by several slots |
| `slot1_public_access/` | Public dashboard, login and registration |
| `slot2_incident_reporting/` | Incident report submission |
| `slot3_report_tracking/` | Report tracking |
| `slot4_dashboards_reporting_guide_settings/` | Dashboards, reporting guide and settings |
| `slot5_incident_management/` | Incident review and management |
| `slot6_access_control_connection_detection/` | Access control and connection detection |

Each slot has its own `models/`, `views/` and `controllers/`. Images, icons and
fonts are in `assets/`.

## MVC rules

- **Models** hold data.
- **Views** show the UI. They contain no app logic and never import Firebase.
- **Controllers** extend `BaseController` and connect views to services.
- **Services** are the only place for Firebase code. They throw `AppException`
  when something fails.

Add route names to `app_routes.dart` and their screens to `app_router.dart`.
