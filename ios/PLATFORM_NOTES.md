# iOS project notes and platform limitations

The iOS Flutter project is checked in and configured to build (deployment target
15.0, which satisfies the 13.0+ requirement). The app UI, Google Maps, and the
permission flow are cross-platform, but **destination monitoring is not yet
fully implemented on iOS**. Treat the iOS build as a foundation, not as a
feature-complete alarm app.

## What is configured

- `ios/Runner/Info.plist`
  - `NSLocationWhenInUseUsageDescription`
  - `NSLocationAlwaysAndWhenInUseUsageDescription`
  - `NSLocationAlwaysUsageDescription`
  - `UIBackgroundModes`: `location`, `fetch`, `remote-notification`
  - `UIRequiredDeviceCapabilities`: GPS / location services
- `ios/Podfile`: iOS 15.0 for the app and all pods.
- Xcode project: Background Modes capability enabled (`com.apple.BackgroundModes`),
  bundle identifier `com.leywin.wakepoint`.
- `flutter_local_notifications`, `geolocator`, `permission_handler`, and
  `google_maps_flutter` all ship iOS implementations.

Signing/team and the App Store bundle configuration still have to be set in
Xcode (`ios/Runner.xcworkspace`). CI builds with `--no-codesign`.

Google Maps on iOS also needs an API key at runtime (`GMSServices` via a
`GMSApiKey` Info.plist entry or AppDelegate setup). The Android build injects
the key from `local.properties`; the iOS build currently has no equivalent
key-injection step, so the map will not render until that is configured.

## What does not work yet

The app's Android implementation provides several features through native code
in `android/app/src/main/kotlin/com/leywin/wakepoint/`:

| Feature | Android | iOS |
| --- | --- | --- |
| Destination geofencing (`com.leywin.wakepoint/geofencing` channel) | Play Services geofencing + boot/geofence receivers | **Not implemented**. The channel falls back: `canUseFullScreenIntent` returns `true`, but `register`/`remove` throw `MissingPluginException`. `TrackingNotifier` surfaces a geofence error and refuses to start monitoring. |
| Alarm tone (`com.leywin.wakepoint/tone` channel) | Native `Ringtone` playback | **Not implemented**. `AlarmService` logs the failure and falls back to vibration. |
| Full-screen alarm over the lock screen | Full-screen-intent + `AlarmActivity` | **Not possible.** iOS has no full-screen-intent equivalent. |
| Persistent trip notification | Ongoing local notification with action | Local notifications are only initialized with Android settings today, so no iOS notification is shown. |

Additional iOS platform constraints that any implementation must account for:

- Background location requires the user to grant **Always** access. iOS often
  grants "While Using" first and only offers "Always" later in Settings, so the
  permission flow cannot assume one prompt is enough.
- `CLLocationManager` region monitoring is limited (about 20 monitored regions
  per app), has a minimum radius practical limit around 100 m, and delivery can
  be delayed. It is not a replacement for continuous high-accuracy tracking.
- iOS suspends apps in the background. A Dart isolate will not reliably run at
  the arrival moment; arrival handling must be done in native code (region
  callbacks or background location updates) and schedule a local notification
  from there.
- Notification sounds are capped (about 30 seconds) and the app cannot take over
  the screen. Critical alerts that bypass silent mode/mute require a special
  Apple entitlement.
- Playing an alarm in the background needs an appropriately configured audio
  session and, if the app is suspended, native playback rather than a Flutter
  method channel call.
- If `remote-notification` background mode is kept, the Push Notifications
  capability and an APNs entitlement/backend must also be configured; nothing in
  the app currently uses remote push.

## Suggested next steps for iOS support

1. Implement a Swift `CLLocationManager` region-monitoring bridge for the
   existing `com.leywin.wakepoint/geofencing` method channel, including
   `register`, `remove`, `consumePendingEvent`, and app-launch event handling.
2. Implement `UNUserNotificationCenter` delivery (including an alarm category
   with a Stop action) and initialize `flutter_local_notifications` with
   `DarwinInitializationSettings` on iOS.
3. Implement native alarm audio/notification playback for arrivals, since a
   suspended Flutter isolate cannot be relied on.
4. Request Always location access through `permission_handler` and guide users
   to Settings when iOS only grants While Using.
5. Add iOS-specific integration tests on a simulator and device tests for
   background behavior; simulator-only widget tests cannot validate geofencing
   or background execution.
6. Configure signing, capabilities, and (if used) APNs before shipping.
