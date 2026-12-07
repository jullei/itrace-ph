# iTrace PH

**Incident Tracking and Reporting System**

iTrace PH is a mobile app for reporting scams and other online incidents in the
Philippines and tracking them through to resolution. It is designed for two
kinds of users:

- **Reporting users** are intended to report incidents, upload evidence and
  track their reports. These features are not built yet.
- **Authorized personnel** review, verify and manage incident reports.

> **Status: in progress.** Log in and registration (Slot 1) use real accounts
> on Supabase, and the officer screens (Slot 5) can use the Node.js backend in
> [`backend/`](backend/README.md); both work on the same PostgreSQL database
> (design in [`Database/`](Database/README.md), Supabase setup in
> [`supabase/`](supabase/README.md)). Without the backend settings the app runs
> on built-in sample data. Slots 2, 3 and 4 are not built yet.

## Technology

- [Flutter](https://flutter.dev) and Dart (Dart SDK `^3.12.2`; developed with
  Flutter 3.44.9 stable)
- Model–View–Controller structure (see [Architecture](#architecture))
- State uses Flutter's built-in `ChangeNotifier` and `ListenableBuilder`;
  navigation uses named routes. Packages: `cupertino_icons`, `http` (backend
  API calls) and `supabase_flutter` (accounts and log in).
- Backend: [Supabase](https://supabase.com) (PostgreSQL database, and Auth for
  accounts, codes and passwords) and a Node.js + Express API in `backend/`
  for the slots' data.
- Inter font, bundled in `assets/fonts/` with its license

## What is implemented

The project is split into six slots. Slots 1, 5 and 6 are **partially
implemented**: several of their screens work, but others are still
placeholders. Slots 2, 3 and 4 have not been started.

| Slot | Area | Status |
|---|---|---|
| 1 | Public access | Partially implemented (see below) |
| 2 | Incident reporting | Not started |
| 3 | Report tracking | Not started |
| 4 | Dashboards, reporting guide and settings | Not started |
| 5 | Incident management (personnel) | Partially implemented (see below) |
| 6 | Access control and connection detection | Partially implemented (sample data) |

### Public screens (Slot 1)

Built from the Main Figma file (Slot 1, frames 1.1 to 1.7), using the design
system below:

- Splash and Welcome
- Guest Home, Explore (Scam Alerts, Safety Tips and About tabs) and Guide
  (Get started and File a report tabs)
- Log In, one page for every role, with its error states, the 15-minute
  lockout after three failed attempts, and the suspended-account page
- Create account, with every Figma validation message, the Verify your
  account code page (email only), Registration unavailable and Account
  created
- Forgot password: email, Verify code, Reset password and Password updated

Log In opens the personnel dashboard for the Authorized Officer. The Reporting
User and Admin homes belong to Slot 4 and open placeholders for now.

With the Supabase settings (see [Run the app](#run-the-app)), accounts are
real: Create account sends a 6-digit code by email, and Log In checks the
password, the 15-minute lockout and suspension in the database. The officer
and Admin accounts are created in Supabase (see `supabase/README.md`). Right
after log in the app opens the backend session that `backend/` checks.

#### Demo accounts without Supabase (sample data, not real people)

Without the Supabase settings, every sample account uses the password
`Demo@1234`, and every verification code is `123456`. No email or SMS is
sent.

| Email | Role | Shows |
|---|---|---|
| `gabrielle.lim@gmail.com` | Reporting User | Slot 4 placeholder |
| `j.reyes@email.com` | Authorized Officer | Personnel dashboard (Slot 5) |
| `m.santos@itraceph.gov.ph` | Admin | Slot 4 placeholder |
| `jdp.acc01@email.com` | Reporting User | Account suspended |

Registering with `r.tan.test@email.com` shows Registration unavailable.
Accounts you create, failed attempts, lockouts and password changes last
only until the app closes.

### Personnel screens (Slot 5)

Working, and connected to the backend and database (with the report status
changes): Personnel Dashboard, Incident Reports, Report Details, Start
Review, Verify, Request Additional Information, Reject, Resolve, Incident
History and Notifications. See [`backend/README.md`](backend/README.md) for the
API and how to switch Slot 5 between sample data and the backend.

## Demo limitations

- **Two ways to run.** With the Supabase settings, log in uses real
  accounts; without them, it compares what you type with the sample accounts
  kept in the app (`slot1_public_access/models/sample_accounts.dart`).
- **Backend sessions last 15 minutes** from log in, as the database requires.
  After that the backend refuses calls and you log in again.
- **Sample data where a slot is not connected yet.** Scam alerts, safety tips
  and the slots not built yet use built-in data (`sample_*.dart` files under
  `models/`).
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

No settings are needed to run on sample data. To use real accounts, create
`env/supabase.json` (the `env/` folder is git-ignored; ask the database owner
for the values, and never commit them):

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<the project's public anon key>"
}
```

### Run the app

```sh
flutter pub get
flutter run -d chrome                                         # sample data
flutter run --dart-define-from-file=env/supabase.json         # real accounts
```

The backend (`backend/`) runs separately; see its README.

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
backend/               Node.js + Express API (see backend/README.md)
supabase/              Supabase database migrations, setup and tests (see supabase/README.md)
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

All data access is in services, never in views, and failures are reported
with `AppException`. Backend clients take the session token from
`lib/shared/services/backend_session.dart`.

## Design

- [Figma Design](https://www.figma.com/design/dwQaasiUc2zaKIquiIXiRE/Main?node-id=0-1&m=dev&t=N5bozT6b1y26x8m6-1)
- [Figma Prototype](https://www.figma.com/proto/dwQaasiUc2zaKIquiIXiRE/Main?node-id=0-1&t=hBMr7rvTBScL2jXq-1)

The links open only for people with access to the Figma file.

### Design system

Figma is the reference for colors, type, spacing and layout, but the screens
are built as app screens rather than copies of the frames:

- **Tokens** in `lib/shared/constants/`: `app_colors.dart`, `app_type.dart`
  (type scale), `app_spacing.dart` (spacing, control sizes, corner radii) and
  `app_motion.dart` (animation timing). The Slot 1 frames are drawn at
  1.055× scale (for example 21.1 = 20 × 1.055), so their values are divided
  back and rounded to a 4 px grid; the personnel frames already use these
  numbers. Buttons are 52 px and fields 48 px tall, so they are easy to tap.
- **Adaptive layout.** Content stays at most 560 px wide and centered on
  tablets and in landscape. Every page scrolls when it is longer than the
  screen (and bounces on iPhone), keeps footers at the bottom when there is
  room, and long forms keep their main button docked above the keyboard.
- **Motion.** Screens and elements fade in, banners and field messages slide
  in and out, tabs fade between content, and the Splash animates and fades
  into Welcome.
- **Icons** are Material icons, the closest match to the Figma ones, so they
  stay sharp at any size and change color with their state.
- **Forms** support autofill, the keyboard's Next and Done keys, and close
  the keyboard when you tap outside a field or scroll. Contact numbers and
  birthdates are spaced as you type (0917 123 4567, 10 / 30 / 2005).
- **Native touches.** On iPhone: the back chevron, the iPhone switch and
  date wheel, and a light tap (haptic) when you pick an option.

Slot 1 uses this system. Slots 5 and 6 still use their own sizes from Figma
and move to it next.
