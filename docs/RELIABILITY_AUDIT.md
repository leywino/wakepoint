# WakePoint Reliability Audit

**Date:** 29 November 2026
**Baseline:** `0.7.1+9`, branch `main` at `a7d8d5d` (17 commits ahead of `origin/main`)
**Scope:** arrival detection → alarm delivery, plus persistence, iOS, tests, diagnostics, CI.

This document is a code-level audit. Anything marked *unverified* was not
executed on a device in this environment (Linux host, no macOS/Xcode, no
physical Android/iOS hardware attached). Do not read a successful Flutter
build as platform verification.

---

## 1. Existing architecture

WakePoint is a Flutter (Dart 3.14 / Flutter 3.50) offline-first app with
Riverpod providers and platform channels. There is no backend, no account and
no telemetry; the only network call is Google Places search.

```
lib/
  main.dart                     bootstrap, diagnostics, onboarding/permission gate
  providers/
    location/
      location_notifier.dart    saved destinations + selection
      tracking_notifier.dart    authoritative trip state machine (719 lines)
      geofence_repository.dart  typed boundary over the geofencing channel
    alarm/alarm_notifier.dart   alarm presentation state, snooze, dismiss
    trip/trip_notifier.dart     trip history + active trip persistence
    settings/, permissions/
  services/
    geofence_service.dart       MethodChannel com.leywin.wakepoint/geofencing
    notification_service.dart   flutter_local_notifications + snooze
    alarm_service.dart          tone (channel) + vibration
    data_transfer_service.dart  JSON backup v1 + GPX
    deep_link_service.dart      wakepoint://start|stop
  pages/                        onboarding, permission, home, add location,
                                alarm, settings, history/detail, data, diagnostics
android/app/src/main/kotlin/com/leywin/wakepoint/
  MainActivity.kt               channels: alarm, tone, geofencing, deeplinks, widget
  GeofenceBroadcastReceiver.kt  Play Services transition → notification
  GeofenceBootReceiver.kt       BOOT_COMPLETED / MY_PACKAGE_REPLACED re-registration
  AlarmActivity.kt              legacy screen-wake trampoline
ios/Runner/
  AppDelegate.swift             channels + GeofenceBridge (Core Location)
  SceneDelegate.swift           deep links
```

### Platform channel contract (`com.leywin.wakepoint/geofencing`)

| Method | Android | iOS |
| --- | --- | --- |
| `register` | Play Services two geofences (`wakepoint_arrival`, `wakepoint_approach`) | `CLCircularRegion` monitoring |
| `remove` | remove geofences, clear prefs, cancel notifications | stop monitoring, clear spec/notification |
| `consumePendingEvent` | read+clear `PENDING_EVENT_KEY` | read+clear `wakepoint_ios_pending_event` |
| `capability` | supported, full-screen access, 100 regions, 100 m | supported, 20 regions, 100 m |
| `canUseFullScreenIntent` | channel + notification + FSI access | `false` |
| native → Dart | `geofenceEvent` from `onNewIntent` when an arrival intent resumes the app | `geofenceEvent` from `didEnterRegion` |

The Dart repository maps `PlatformException.code` to user-facing text and
turns `MissingPluginException` into an explicit "not available" failure.

---

## 2. Critical state transitions

`TrackingNotifier` is the only place that may start/stop monitoring or turn a
geofence event into an alarm. Everything else (`HomeScreen`, deep links,
notification actions, the widget) calls into it.

```
                    ┌──────────────────────────── persisted active trip ───┐
                    │                                                       │
  idle ──start──▶ starting ──register ok──▶ tracking ──arrival──▶ alarm_active
   │                 │                         │                      │
   │                 └─failure─▶ idle          │                      ├─stop──▶ idle + history(cancelled)
   │                                           │                      ├─snooze─▶ tracking + snooze scheduled
   └◀──────────────────── stop ────────────────┘                      └─stop──▶ idle + history(alarmTriggered)
```

Invariants the code intends to uphold:

1. One active trip at a time; `startTrip` returns the existing active trip.
2. `stopTracking` is idempotent — concurrent callers share one cleanup.
3. A geofence event whose `tripId` is not the active trip is ignored.
4. An arrival for an inactive trip is ignored.
5. Restoration reconciles both `active_trip_created_at` and the persisted
   `TripModel`.
6. Trip history is written once per stop.

Existing serialization helpers: `_toggleInFlight`, `_stopOperation`,
`_restoringTripId`, and a `Completer` gate (`waitUntilReady`) so cold-start
deep links do not outrun restoration.

### Defects found in this path

| # | Severity | Defect |
| --- | --- | --- |
| T1 | **Critical** | Android `registerGeofences` deletes `PENDING_EVENT_KEY` on every successful registration. Restoration re-registers the geofence *before* `consumePendingEvent`, so an arrival that happened while the process was dead is destroyed exactly when it is needed. |
| T2 | **Critical** | iOS `GeofenceBridge.register` does `defaults.removeObject(forKey: pendingKey)` for the same reason. |
| T3 | **High** | A live arrival is persisted natively *and* pushed to Dart. Dart handles it but never clears the native copy, so the next cold start replays an already-presented arrival. |
| T4 | **High** | `_handleGeofenceEvent` requires `state.isTracking`; during restoration `isTracking` is still false while `_restoringTripId` is set. An `INITIAL_TRIGGER_ENTER` fired immediately after re-registration is dropped. |
| T5 | **High** | No per-trip arrival idempotency. After a dismiss or a snooze expiry, a repeated ENTER (Play Services re-delivery, reboot restore, duplicate native notification tap) can ring again for the same trip. |
| T6 | **High** | `stopTracking` can run while `toggleTracking` is mid-registration. `_toggleInFlight` only guards starts; a stop during start clears state, then the start writes `isTracking: true` and an active trip id afterwards → the UI claims to monitor a geofence that was just removed. |
| T7 | Medium | Post-registration persistence failures (active trip id, trip record) are unhandled: the geofence stays registered while the app reports idle, or vice versa. |
| T8 | Medium | Editing a destination's coordinates/radius during an active trip does not re-register the geofence. Only selection removal is watched. |
| T9 | Medium | Settings-triggered re-registration is fire-and-forget and unserialized; two quick threshold changes can race `remove`/`add` on the native side. |
| T10 | Medium | `_restoreActiveTrip` ignores native event-consume errors and still completes `_ready`, silently dropping a pending event. |
| T11 | Low | Route recording restarts on `routeRecordingEnabled` toggle and seeds from `state.lastKnownPosition`, which is null after restoration (only the start position is recorded on a fresh trip). |

---

## 3. Android implementation

**Registration.** `MainActivity.registerGeofences` checks fine + background
location, clamps the arrival radius to ≥100 m, builds an `INITIAL_TRIGGER_ENTER`
request, removes both IDs then adds them. Success persists `active_name`,
`active_id` and `active_spec` (JSON) for boot recovery. Failures surface as
`PlatformException` and the Dart repository rethrows a typed
`GeofenceRegistrationException`.

**Delivery.** `GeofenceBroadcastReceiver` reads `GeofencingEvent`, ignores
errors, returns early when no `active_spec` exists, and posts an approach or
arrival notification. Arrival also writes a single-slot pending event and
launches `MainActivity` via a full-screen `PendingIntent`.

**Restoration.** `GeofenceBootReceiver` handles `BOOT_COMPLETED` and
`MY_PACKAGE_REPLACED`, re-adds geofences from `active_spec` if permissions are
still present. It does *not* remove before adding, and it does not restore the
tracking notification.

**Alarm presentation.** Arrival notification: `IMPORTANCE_HIGH` channel,
`CATEGORY_ALARM`, `PRIORITY_MAX`, `setFullScreenIntent(..., true)`, ongoing,
public visibility, one "Stop trip" action. `AlarmActivity` is a trampoline
that turns the screen on and re-launches `MainActivity`.

**Risks / observations**

- `AlarmActivity` is `android:exported="true"` with no permission: any app can
  start it and force the screen on. It is also redundant — the full-screen
  intent already launches `MainActivity` — and its `onCreate` ignores
  `getIntent()` nullability.
- Duplicate arrival delivery is unguarded at the receiver: every ENTER posts a
  notification and rewrites the pending event.
- `GeofenceBootReceiver` re-adds geofences with `FLAG_UPDATE_CURRENT` but never
  removes stale IDs first, and swallows every exception with no log.
- `MainActivity.onNewIntent` forwards arrival events without a timestamp, so
  Dart always treats them as "now" (already more permissive than the elapsed
  event).
- Exact alarms are used only for snooze; the app checks
  `canScheduleExactNotifications()` and falls back to inexact. Snooze is
  therefore non-exact unless the user grants the restricted permission.
- Full-screen intent access is checked on Android 14+ (`canUseFullScreenIntent`,
  target SDK 36) and the user is sent to the settings page. This is correct but
  the check is a snapshot, not a guarantee of delivery.
- `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` is declared; Play policy generally
  disallows it unless the core function qualifies. This app arguably
  qualifies, but the listing must justify it.
- Doze/OEM killers (Xiaomi, Oppo, vivo) can still suppress delivery. Nothing in
  the app can guarantee otherwise; the honest mitigation is diagnostics and
  battery-optimization guidance, both present.

---

## 4. iOS implementation

**Region monitoring.** `GeofenceBridge` owns one `CLLocationManager`, created at
`AppDelegate` init so region events can be delivered on a system relaunch.
`register` requires `.authorizedAlways`, otherwise requests it and returns
`BACKGROUND_LOCATION_REQUIRED`. Arrival and approach regions use fixed
identifiers; the spec is persisted in `UserDefaults`.

**Delivery.** `didEnterRegion` reads the persisted spec, writes a single-slot
pending event and pushes `geofenceEvent` when a Flutter engine is attached.
`didEnterRegion` for arrival posts a `UNNotificationRequest` immediately
(trigger `nil`) with `.default` sound and category `wakepoint_alarm`.

**Deep links.** `SceneDelegate` captures cold-start and foreground URLs into a
shared router; `getInitialLink` consumes the cold-start link once.

**Unverified / risks**

- **Not compiled.** No macOS/Xcode in this environment. `flutter build ios`
  cannot run here; CI defines a macOS job, but that job has not been observed
  pass. Treat every Swift statement below as static review.
- `AppDelegate` uses `FlutterImplicitEngineDelegate` /
  `didInitializeImplicitFlutterEngine`, which is a recent Flutter API. It must
  match the Flutter version pinned by CI (`3.50.0`); this cannot be checked
  without building.
- `register` clears the pending event (T2) and has the same replay bug as
  Android.
- Authorization is only requested inside `register`. If the user upgrades from
  "While Using" to "Always" in Settings and returns, nothing re-registers the
  regions; the trip remains "tracking" with no monitoring.
- `capability` returns `supported: true` without checking
  `CLLocationManager.isMonitoringAvailable` or the authorization status.
- The `wakepoint_alarm` notification category is registered only by
  `flutter_local_notifications` during Dart initialization. If a region event
  wakes the app before Flutter initializes, the notification still displays but
  its "Stop trip" action is unregistered (iOS falls back to opening the app).
- iOS does **not** relaunch a force-quit app for region events. Region
  monitoring is also paused by Low Power Mode and is limited to ~20 regions
  with a practical minimum radius near 100 m. These are OS limits, not bugs.
- No alarm audio bridge on iOS. The in-app alarm vibrates; a background
  arrival relies on the notification sound. This is honest in the UI (sound
  picker hidden) but is a product limitation.
- `SceneDelegate` is only used when `UIScene` lifecycle is active; the
  `UIApplicationSceneManifest` is present, so fine on iOS 15+.

---

## 5. Known platform limitations (cannot be fixed in code)

| Capability | Android | iOS |
| --- | --- | --- |
| Full-screen alarm over lock screen | Yes, with notification + FSI access; OEM/Doze caveats | **No** equivalent |
| Alarm audio while backgrounded | Yes (tone channel from Flutter activity) | Notification sound only, ≤30 s, silenced by mute |
| Relaunch after user force-quit | Boot/package-replaced only | **No** |
| Geofence delivery latency | Seconds–minutes; `setNotificationResponsiveness(10 s)` is a hint | Minutes; Low Power Mode delays |
| Minimum radius | 100 m enforced | ~100 m practical |
| Max regions | 100 per app | 20 per app |
| Exact timing | Exact-alarm permission required | Not applicable |

---

## 6. Existing test coverage (measured)

`flutter analyze`: no issues. `flutter test --coverage`: **181 tests pass**,
line coverage **64.1% (3216/5017)**. CI enforces 60%.

Well covered: `TrackingNotifier` 74.6%, `AlarmNotifier` 80.0%,
`LocationNotifier` 81.6%, `GeofenceRepository` 82.0%.

Gaps that matter:

| File | Coverage |
| --- | --- |
| `lib/pages/trip_detail_screen.dart` | 0.0% (0/182) |
| `lib/pages/diagnostics_screen.dart` | 0.6% (1/173) |
| `lib/pages/data_management_screen.dart` | 22.6% |
| `lib/widgets/auto_complete_textfield.dart` | 16.4% |
| `lib/design/app_colors.dart` | 9.1% |
| `lib/pages/permission_screen.dart` | (low; permission flow only) |

There is no `integration_test/` target despite `integration_test` being a
dependency. Native behaviour is exercised only through fakes, which proves the
Dart contract, not the platform.

---

## 7. Reliability risks, ranked

1. **Pending arrival lost on restore** (T1/T2) — the single most damaging bug:
   the alarm silently never fires in the exact scenario the app exists for.
2. **Duplicate alarm** (T3/T5) — erodes trust and wakes the user twice.
3. **Restoration race drops an immediate ENTER** (T4).
4. **Start/stop interleaving leaves native and UI state divergent** (T6/T7).
5. **iOS permission upgrade never re-registers** — app says "tracking", nothing
   is monitored.
6. **No schema migration framework** — repositories tolerate legacy shapes but
   nothing versions the whole store, backs up before change, or reports a
   migration failure.
7. **Diagnostics can report "ready" without proving registration.** It shows
   stored booleans and a capability snapshot.

## 8. Data integrity risks

- `SharedPreferences` holds destinations, trips, active trip, settings, route
  breadcrumbs (bounded at 2000 points), diagnostics and native geofence spec.
- Trips and locations already have `schemaVersion: 2` envelopes and skip
  malformed records individually — good.
- There is no app-level schema marker, no pre-migration backup, and no
  idempotency check, so a future migration would have no safe ground to stand
  on.
- Backup import validates before writing and caps at 20 MB — good. GPX escaping
  is correct.
- Two independent "active trip" records exist (`active_trip_created_at` and
  `active_trip`). They can disagree; restoration prefers the id and reconciles,
  but this duplication is the root of several partial-failure states.

## 9. Security / privacy concerns

- No secrets are committed. Maps keys are injected from `local.properties` /
  xcconfig; release logs redact values.
- `AlarmActivity` exported without permission (screen-wake DoS).
- Diagnostic logs redact coordinates and keys; verify new log lines preserve
  that.
- Deep links are unauthenticated (`wakepoint://start?locationId=`), which is
  acceptable because they can only start a saved destination and the user is
  prompted by the foreground UI, but a malicious link can start a trip.
- No analytics, no precise coordinates transmitted.

## 10. Prioritized implementation plan

| Checkpoint | Work |
| --- | --- |
| 1 | This audit; baseline verification |
| 2 | Harden `TrackingNotifier`: pending replay, restoration race, per-trip arrival idempotency, start/stop serialization, rollback on persistence failure, destination-edit re-registration |
| 3 | Android: stop wiping pending on register, receiver dedupe, boot cleanup + logging, unexport `AlarmActivity`, forward timestamps |
| 4 | iOS: preserve pending across registration, authorization-change re-registration, capability honesty, native notification category |
| 5 | Alarm delivery: cancel native arrival notification on snooze/dismiss, single-alarm guarantee |
| 6 | Versioned persisted-data schema with idempotent, backed-up migration |
| 7 | Tests: tracking transitions, trip detail, diagnostics, data management, autocomplete, native channel contracts |
| 8 | Diagnostics: real registration state, last successful update, actionable states |
| 9 | Remove legacy Ola code and unused dependencies; verify no dead channels |
| 10 | Docs (state diagram, iOS device checklist), CI formatting check, final verification |

**Non-goals:** replacing SharedPreferences with SQLite (data volume does not
justify it), native iOS alarm audio, Live Activity, remote push.

---

## 11. Remediation status

The checkpoints above were implemented on `improvement/reliability-overhaul`.
This section records what changed and, explicitly, what has been proven.

### Fixed

- T1/T2: both platforms keep a pending event that belongs to the trip being
  restored; Dart acknowledges it with `clearPendingEvent` after the alarm is
  presented.
- T3: a live arrival is acknowledged instead of being replayed next launch.
- T4: `_restoringTripId` makes an ENTER delivered during restoration valid.
- T5: per-trip idempotency (in-process set + persisted `alarmTriggered`).
- T6/T7: a stop during start waits for the start and cleans up; persistence
  failures roll the native geofence back.
- T8/T9: destination geometry edits and settings changes re-register through a
  serialized operation.
- T10: pending replay is bounded and errors are reported.
- Android: receiver-level dedupe, boot recovery removes stale IDs and logs
  failures, event timestamps forwarded, `AlarmActivity` no longer exported.
- iOS: authorization upgrade re-registers, native notification category,
  honest `capability`/`status`, pending preserved across registration.
- Persistence: app-level schema marker, pre-migration backup, idempotent
  migration.
- Diagnostics: real registration state, authorization, monitored region count,
  notification/exact-alarm state, last native event, last fix, storage schema.
- Removed the unused Ola place-search path, its models and the unused `rxdart`
  dependency.

### Verification tiers

| Tier | Contents |
| --- | --- |
| Automated tests | 223 tests pass; line coverage 76.8% (3938/5126). `flutter analyze` clean; `dart format` clean. |
| Android build | **Verified:** `flutter build apk --debug` succeeds. This caught and fixed a wrong API (`canScheduleExactAlarms`). |
| Android hardware | **Partially verified** on a physical A015 running Android 17 (API 37): the debug APK installs, launches to first frame with no crash, and the native `capability`, `status`, `canUseFullScreenIntent` and `consumePendingEvent` channel methods answer. |
| Android geofence delivery | **Not verified on hardware.** Needs granted background location plus physical movement. The transient integration-test install clears runtime permissions, so registration/arrival remains a manual test. |
| iOS hardware | **Not run.** No Mac, no device attached. |
| iOS build | **Not run.** The Linux IPA pipeline was not invoked. |
| Static review only | All Swift changes in this branch; Kotlin compiles but runtime geofence behaviour was not exercised. |
| OS limits | Force-quit relaunch (iOS), full-screen alarm (iOS), Doze/OEM throttling, region latency. |

### Remaining known gaps

- The device integration suite is a launch/channel smoke test. It passed on
  Android 17 hardware but does not simulate movement, so arrival delivery is
  still unverified on hardware.
- The 25 s location-fix timeout is enforced in code but not covered by an
  automated test (it would need a controllable clock).
- Secondary screens still have modest coverage (`settings_screen.dart`,
  `permission_screen.dart`).
