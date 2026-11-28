# Tracking state machine

`TrackingNotifier` (`lib/providers/location/tracking_notifier.dart`) is the
only component allowed to start or stop destination monitoring and the only
path that may turn a platform geofence event into an alarm. Screens, deep
links, notification actions and the home-screen widget all call into it.

## States

| State | Meaning |
| --- | --- |
| `idle` | `isTracking == false`, `isInitializing == false` |
| `starting` | `isInitializing == true`; permission check, position fix, native registration |
| `tracking` | `isTracking == true`, `activeTripId != null`, native registration accepted |
| `approaching` | `tracking` + last progress event was the approach region |
| `alarm` | `AlarmNotifier.isActive == true`; `TripModel.alarmTriggered` persisted |
| `snoozed` | alarm not active, `snoozeUntil` in the future, tracking continues |

## Transitions

```
                    ┌──────────────── persisted active trip ────────────────┐
                    │                                                       ▼
  idle ──start──▶ starting ──register ok──▶ tracking ──arrival──▶ alarm ──stop──▶ idle
   ▲                 │                        │  │                 │
   │                 └─failure──▶ idle        │  └─approach──▶ approaching
   │                                          │                 │
   │                                          └─stop──▶ idle + history(cancelled)
   │                                                             ▲
   └──────────────── stop (from alarm, deep link, action) ────────┘
                                        │
                                        └─snooze──▶ snoozed ──timeout/resume──▶ alarm
```

### Start

1. Reject if a stop is in flight (await it) or a start is already running
   (await it) — `toggleTracking`.
2. `isInitializing = true`.
3. Check platform capability; on Android require alarm/full-screen access.
4. Acquire one high-accuracy position; refuse to start inside the radius.
5. Ensure background location permission.
6. Register the native geofence.
7. Persist the active trip id, create the trip record, show the tracking
   notification.
8. `isTracking = true`, start opt-in route recording.

Failure at any step after registration rolls the native geofence back and
clears persisted state (step 7 catch). Failure before registration simply
returns to `idle`.

### Stop

Idempotent. A single `_stopOperation` future is shared by all callers. A stop
requested while a start is in flight waits for the start to settle, then runs
the same cleanup, so a registration can never outlive the stop.

Cleanup order: clear in-memory state → clear persisted active trip id → remove
native geofence and pending event → cancel notifications → write history
(`cancelled`, or `alarmTriggered` if an alarm was active) → dismiss alarm.
Presentation updates (widget, Live Activity) are fire-and-forget and never
gate the transition.

### Arrival

```
native ENTER ─▶ GeofenceEvent parsed
   ├─ malformed / error ─▶ logged, ignored
   ├─ no active/restoring trip ─▶ ignored
   ├─ tripId mismatch ─▶ ignored
   ├─ already delivered for this trip? ─▶ ack pending event, ignored
   └─ otherwise ─▶ mark state, AlarmNotifier.trigger, ack native pending event
```

Guard for "already delivered": an in-process set plus the persisted
`TripModel.alarmTriggered`. The persisted flag means a restart cannot re-ring
a trip whose alarm the user already heard; the in-process set closes the window
before that flag is written.

The native pending event is acknowledged only after the alarm state exists. A
crash between the native event and acknowledgement therefore replays the
arrival on the next launch; a crash after acknowledgement does not.

### Restoration

1. Load `active_trip_created_at`; fall back to the persisted active trip's
   destination id.
2. If the destination no longer exists, clear the id and cancel the trip.
3. Otherwise select it, set `_restoringTripId`, re-register the geofence, show
   the tracking notification, ensure the trip record exists, restore
   `isTracking`.
4. Clear `_restoringTripId`, then drain native pending events and handle them.
   `_restoringTripId` makes an ENTER delivered *during* registration valid,
   which is the exact race a cold-start arrival hits.
5. Re-present a snooze that came due while the app was not running.

## Invariants and where they are tested

| Invariant | Test |
| --- | --- |
| Start is idempotent | `overlapping start requests register one geofence` |
| Stop is idempotent and records history once | `overlapping stop requests record trip history once` |
| Stop during start leaves nothing registered | `a stop during start leaves no orphaned geofence or trip` |
| One arrival, one alarm | `a repeated arrival for the same trip does not ring twice` |
| Cold-start arrival replays | `replays an arrival captured while the process was dead` |
| Arrival during restoration is not dropped | `an arrival delivered during restoration still raises the alarm` |
| Stale trip events are ignored | `ignores arrival events from a different trip` |
| Failed registration leaves the app idle | `a failed geofence registration leaves the app idle` |
| Destination edits re-register | `moving the active destination re-registers the geofence` |

All of the above use a fake `GeofenceRepository`; they verify the Dart state
machine, not Play Services or Core Location delivery.
