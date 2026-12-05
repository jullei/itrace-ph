# iTrace PH

**Incident Tracking and Reporting System**

iTrace PH is a mobile app for reporting scams and other online incidents in the
Philippines and tracking them through to resolution. It is designed for two
kinds of users:

- **Reporting users** are intended to report incidents, upload evidence and
  track their reports. These features are not built yet.
- **Authorized personnel** review, verify and manage incident reports.

> **Status: frontend prototype.** This app has screens only. There is no
> backend, Firebase or real login, and the app is not connected to a database.
> All data shown is built-in sample data, and nothing you do in the app is
> saved. The database design (PostgreSQL scripts, Data Dictionary and ERD) is
> in [`Database/`](Database/README.md) and is not used by the app yet.

## Technology

- [Flutter](https://flutter.dev) and Dart (Dart SDK `^3.12.2`; developed with
  Flutter 3.44.9 stable)
- Model–View–Controller structure (see [Architecture](#architecture))
- State uses Flutter's built-in `ChangeNotifier` and `ListenableBuilder`;
  navigation uses named routes. The only package dependency is
  `cupertino_icons`.
- Inter font, bundled in `assets/fonts/` with its license

## What is implemented

The project is split into six slots. Slots 1 and 5 are **partially
implemented**: several of their screens work, but others are still
placeholders. Slots 2, 3, 4 and 6 have not been started.

| Slot | Area | Status |
|---|---|---|
| 1 | Public access | Partially implemented (see below) |
| 2 | Incident reporting | Not started |
| 3 | Report tracking | Not started |
| 4 | Dashboards, reporting guide and settings | Not started |
| 5 | Incident management (personnel) | Partially implemented (see below) |
| 6 | Access control and connection detection | Not started |

### Public screens (Slot 1)

Implemented:

- Splash
- Welcome
- Public Dashboard
- Scam Alerts
- Safety Tips
- About
- Account type selection
- Authorized Personnel Login: the form works visually, but **nothing is
  checked**. Log in opens the personnel dashboard whatever you type.

Placeholders (a "coming soon" page): Reporting User Login, Registration,
Reporting Guide.

### Personnel screens (Slot 5)

Implemented:

- Personnel Dashboard
- Incident Reports
- Report Detail
- Evidence Review
- Verify Report
- Incident Records
- Incident Management
- Internal Notes
- Progress Monitoring
- Incident History

Detail screens show real content only for the reports and incidents that have
sample details; others show a placeholder.

Placeholders: Notifications, Request Additional Information, Reject Report,
Assign Incident, Resolve Incident, Related Incidents, Manage Evidence & Access.
The bottom navigation's **Related** and **Access** tabs open placeholders.
The **View incident history** action on Report Detail also opens a
placeholder; the Incident History screen itself works when opened from
Incident Management.

## Demo limitations

- **No authentication.** The personnel screens are open to anyone. They must be
  protected by real login before any release.
- **No backend.** There are no APIs and no Firebase, and the app does not
  connect to the database in `Database/`. Firebase is planned but not
  connected or configured.
- **Sample data only.** Reports, incidents, scam alerts, personnel and
  timelines are built into the app (`sample_*.dart` files under `models/`).
- **Actions behave in different ways.** None of them change any stored data:
  - Some are **disabled** and shown greyed out, for example Save
    categorization, Add Note, updating progress and Download on evidence.
  - Some **open a placeholder page**, for example Request Additional
    Information, Reject Report, Reassign Incident, Resolve Incident and
    Notifications.
  - Some **simulate a result** on screen only. For example, completing Verify
    Report shows a confirmation, but no findings are saved, the report status
    does not change and no notification is sent.
- **Nothing is saved between sessions.** Any change you make on screen, such
  as checklist ticks or form input, exists only while that screen is open and
  is never stored. The app always starts again from the same sample data.
- Screens with demo-only actions show a "Demo only" notice explaining what
  does not work.

## Getting started

### Prerequisites

- Flutter SDK (stable channel) with Dart `3.12.2` or newer
- Chrome, an Android emulator or device, or another platform Flutter supports

No accounts, API keys or environment files are needed.

### Run the app

```sh
flutter pub get
flutter run -d chrome
```

To run on another device, list devices with `flutter devices` and pass its ID
to `flutter run -d`.

The app has been checked on Chrome and an Android emulator. The iOS, macOS,
Windows and Linux folders are Flutter's standard project files and have not
been tested.

### Check your work

```sh
flutter analyze
flutter test
```

## Project structure

```text
lib/
  main.dart            App entry point
  app/                 App widget, theme, route names and router
  shared/
    constants/         Colors, text styles, sizes and fixed values
    models/            Models used by several slots
    utils/             Base controller, validators, navigation helpers
    widgets/           Widgets used by several slots
  slot1_public_access/
  slot2_incident_reporting/
  slot3_report_tracking/
  slot4_dashboards_reporting_guide_settings/
  slot5_incident_management/
  slot6_access_control_connection_detection/
assets/
  icons/               App icons and images
  fonts/               Inter font files and license
test/                  Widget tests
Database/              PostgreSQL scripts, Data Dictionary and ERD (see Database/README.md)
```

The implemented slots (1 and 5) keep their code in `models/`, `views/` and
`controllers/` folders, and screen components used by only one slot live in
that slot's `views/widgets/`. Slots 2, 3, 4 and 6 have the same three folders,
but they contain only empty `.gitkeep` files that keep the folders in Git.

## Architecture

- **Models** hold data. Sample data also lives here for now.
- **Views** build the UI. They contain no app logic.
- **Controllers** handle actions and navigation and notify views when
  something changes. Views rebuild with `ListenableBuilder`. Controllers
  that run long actions extend `BaseController`, which tracks loading and
  error states.

Add new route names to `lib/app/app_routes.dart` and their screens to
`lib/app/app_router.dart`. Routes whose screens aren't built yet use
`RoutePlaceholder`.

When a backend is added, the plan is to put all data access in services, keep
Firebase code out of views, and report failures with `AppException`.

## Design

- [Figma Design](https://www.figma.com/design/dwQaasiUc2zaKIquiIXiRE/Main?node-id=0-1&m=dev&t=N5bozT6b1y26x8m6-1)
- [Figma Prototype](https://www.figma.com/proto/dwQaasiUc2zaKIquiIXiRE/Main?node-id=0-1&t=hBMr7rvTBScL2jXq-1)

The links open only for people with access to the Figma file.
