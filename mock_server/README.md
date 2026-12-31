# REBS mock API

A small HTTP server in Dart. Data lives in memory: restarting it, or a reset, brings back the starting data.

```bash
dart pub get
dart run bin/server.dart
```

It listens on `127.0.0.1:8080`. Options: `--port 9000`, `--scenario slow`, and `--host 0.0.0.0` to let a phone on the same Wi-Fi connect. It has no login, so use `0.0.0.0` only on a network you trust.

## Endpoints

| Endpoint | Answers |
|---|---|
| `GET /employee/me` | Employee and office settings |
| `GET /attendance?month=YYYY-MM` | One record per day, newest first |
| `POST /attendance/events` | 201 new, 200 repeat of the same `eventId`, 409, 422 |
| `GET /leave/balance` | Available and total days for each leave type |
| `GET /leave/requests` | Requests, newest first |
| `POST /leave/requests` | 201 new, 200 repeat of the same `requestId`, 422 with `fieldErrors` |

```json
POST /attendance/events
{ "eventId": "a uuid", "type": "check_in", "occurredAt": "2026-01-02T03:35:00Z", "latitude": 11.2588, "longitude": 75.7804 }

POST /leave/requests
{ "requestId": "a uuid", "type": "casual", "startDate": "2026-01-05", "endDate": "2026-01-06", "reason": "Family function" }
```

Errors look like `{ "code": "ATTENDANCE_EXISTS", "message": "...", "fieldErrors": {} }`.

## Scenarios

Pick one in the app (Profile, Reviewer tools), or from a terminal:

```bash
curl -X POST localhost:8080/__mock/scenario -d '{"id":"timeout_after_save"}'
```

```bash
curl -X POST localhost:8080/__mock/reset
```

| Scenario | What happens |
|---|---|
| `success` | Normal answers |
| `slow` | Every answer takes 3 s, which is within the app's 8 s limit |
| `timeout_before_save` | Nothing is answered in time and nothing is saved |
| `timeout_after_save` | A submission is saved but its answer never arrives. A retry with the same ID is answered |
| `server_error` | 500 for everything |
| `duplicate_attendance` | Another device records the attendance first, so the app gets a 409 |
| `leave_rejected` | 422 with a field error, for leave that passes the app's own checks |

A scenario stays on until it is changed. `/__mock/...` is never affected by one.

## Tests

```bash
dart test
```
