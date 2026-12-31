# REBS HRMS

An employee workspace for Android and iOS that keeps working without a connection: attendance with a location check, leave requests, and a dashboard. It talks to the mock HTTP API in [`mock_server/`](mock_server/README.md).

## Run it

You need Flutter 3.50.2 or later, the version it was built and tested with.

Start the server:

```bash
cd mock_server && dart pub get && dart run bin/server.dart
```

In a second terminal, start the app:

```bash
flutter pub get && flutter run
```

| Running on | Server address | What to do |
|---|---|---|
| Android emulator | `http://10.0.2.2:8080` | Nothing, this is the default |
| iOS Simulator | `http://localhost:8080` | Nothing, this is the default |
| A phone on the same Wi-Fi | `http://<computer's IP>:8080` | Start the server with `--host 0.0.0.0`, then set the address in Profile, Reviewer tools |

`--dart-define=API_URL=http://...` changes the default. The app needs the server once, to load the employee and office settings. After that it opens offline.

Build the debug APK, which lands in `build/app/outputs/flutter-apk/app-debug.apk`:

```bash
flutter build apk --debug
```

### Simulating a location

The office is at 11.2588, 75.7804 with a 200 m radius, set by the server (`mock_server/lib/src/store.dart`). To check in from anywhere else, open **Profile, Reviewer tools, Location** and choose *At the office*. The other choices show each refusal: 500 m away, permission denied, denied permanently, location off, and no GPS signal. *Real GPS* is the default, and also works with a location set in the emulator or simulator.

Reviewer tools are hidden in release builds unless built with `--dart-define=REVIEWER_TOOLS=true`.

### Tests

```bash
flutter test
```

```bash
cd mock_server && dart test
```

The app tests run the real screens, database code and queue against the mock server's own code, not against fake repositories.

| Required test | Where |
|---|---|
| Check-out without check-in is refused | `test/attendance_test.dart`, "rules" |
| A retry creates no duplicate | `test/attendance_test.dart`, "saved but unanswered" |
| Pending events survive a restart and sync in order | `test/attendance_test.dart`, "sync" |
| Overlapping leave is refused | `test/leave_rules_test.dart` |
| Widget test for loading, error and pending | `test/screens_test.dart` |

## Architecture

```text
lib/
  core/         HTTP client, SQLite, clock, location, theme, shared widgets
  features/     dashboard, attendance, sync, leave, employee, profile, shell
    <feature>/  view, widget, controller, domain, data, model
mock_server/    the API, its rules and its scenarios
```

Calls go one way: **view, controller, rules and repository, API or SQLite**. Rules (`attendance_rules.dart`, `geofence.dart`, `leave_rules.dart`) are plain Dart with no Flutter or GetX, so they are tested directly. GetX handles state, routing and dependency injection. `AppServices.create` in `lib/core/helper/app_binding.dart` is the one place where the parts are connected.

Every data screen extends `LoadController`: it shows saved data at once, then refreshes from the server. If the refresh fails, the saved data stays, marked with its time.

### Offline attendance

1. A tap checks the day's rules, then the location.
2. The event is written to SQLite with a new UUID, the `eventId`, before any request starts. The rule check and the insert share one transaction, and a unique index backs them up, so repeated taps save one event.
3. The queue sends events one at a time, oldest first. An event that fails holds back the ones after it.

| Server's answer | What the app does |
|---|---|
| 201, or 200 for a repeat | Synced |
| No connection, timeout, 5xx | Stays Pending Sync, tries again later with the same `eventId` |
| 409, attendance already exists | Rejected with the reason. The server's record is loaded, and check-out is still possible |
| 422 on a check-in | Rejected, together with the check-out that depended on it |

Sync runs at start, on returning to the app, when a connection returns, after a new event, on a growing delay after failures (5 s up to 5 min), and with **Sync Now**.

### Why a retry cannot create a duplicate

After a timeout the app cannot know whether the server saved the event, so it neither gives up nor makes a new one. It sends the same event with the same `eventId`. The server looks that ID up first: if it is known, it returns the original record with 200 and saves nothing. The ID is stored on the phone before the first attempt, so this also holds if the app is closed in between. Leave uses a `requestId` in the same way, kept in memory while the app is open.

To see it: choose *Saved, no answer* in Reviewer tools and check in. The event stays pending for about 8 seconds, then the retry marks it Synced, and the server has one record.

### What a production server must enforce

The app's checks are for quick, clear feedback. A changed app could skip them, so the server has to check again:

- Identity from a login, never from the request body
- A unique `eventId`, and a unique employee, date and type, as database constraints
- Check-in before check-out, and the working date from the company timezone
- Plausible times, keeping both the phone's time and the time received
- Distance from the office. GPS can be faked, so this needs further signals, such as device attestation or office Wi-Fi
- Every leave rule, inside a transaction, so two requests cannot spend the same balance

The mock server checks all of these except identity and device signals.

## Features

- Dashboard: employee, today's status and times, running total, leave balance, latest five records
- Check-in and check-out once per day, with GPS, a 200 m limit and all permission results
- Offline queue with Pending Sync, Synced and Rejected
- Attendance history by month, with a status filter
- Leave balance, requests, and a form with local and server validation
- Loading, empty, error and offline states
- Layout checked at four sizes, from 320 dp wide with large text to a tablet

## Assumptions

- Every calendar day is a working day. A check-in and its check-out fall on the same company date.
- The company timezone comes from the server and decides what "today" is, whatever the phone's timezone.
- Casual and Sick leave have separate balances, and pending requests already count against them.
- Leave days are calendar days, including weekends.
- The reason needs 10 characters, not counting spaces.
- The gauge fills up over 8 hours. This is only for display.
- A position less precise than 200 m is refused, because it cannot show whether someone is at the office.
- The server refuses attendance older than 7 days or more than 5 minutes ahead.

## Limitations

- No login, as the assignment leaves it out. There is one employee.
- Sync needs the app to be open. Nothing runs in the background.
- The time comes from the phone, so a wrong clock gives a wrong time. The server only refuses times that are clearly off.
- Simulated GPS on the phone is not detected.
- If the app is closed after a leave request times out, its `requestId` is lost. The server's overlap rule still stops a second copy.
- A rejected event cannot be edited or sent again. The employee makes a new one if the day still allows it.
- Saved data is not encrypted.

## Time spent

_To be filled in by the author._

## Use of AI

This project was built with Claude Code (Anthropic). It was used for planning, for writing the app, the mock server, the tests and this README, and for running the checks. The author set the direction and supplied the design reference and the architecture preferences.

## Font

Urbanist, under the SIL Open Font License (`assets/fonts/OFL-urbanist.txt`).
