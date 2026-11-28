# iOS project notes and platform limitations

The iOS Flutter project is checked in and configured with deployment target
15.0 (matching the Podfile). Destination monitoring, deep links and local
notifications now have native implementations in `ios/Runner/AppDelegate.swift`
and `ios/Runner/SceneDelegate.swift`. **The iOS target has not been compiled or
run during this work** because the development environment has no macOS/Xcode.
Treat these notes as an implementation description, not as device verification.

## What is configured

- `ios/Runner/Info.plist`
  - `NSLocationWhenInUseUsageDescription`
  - `NSLocationAlwaysAndWhenInUseUsageDescription`
  - `NSLocationAlwaysUsageDescription`
  - `UIBackgroundModes`: `location` (region monitoring only; no background
  fetch or remote-push claim)
  - `UIRequiredDeviceCapabilities`: GPS / location services
  - `CFBundleURLTypes` for the `wakepoint://` deep-link scheme
  - `UIApplicationSceneManifest` pointing at `SceneDelegate`
- `ios/Podfile`: iOS 15.0 for the app and all pods.
- Xcode project: Background Modes capability enabled
  (`com.apple.BackgroundModes`), bundle identifier `com.leywin.wakepoint`.
- `flutter_local_notifications`, `geolocator`, `permission_handler`, and
  `google_maps_flutter` all ship iOS implementations.

Signing/team and the App Store bundle configuration still have to be set in
Xcode (`ios/Runner.xcworkspace`). CI builds with `--no-codesign`.

Google Maps on iOS also needs an API key at runtime (`GMSServices` via a
`GMSApiKey` Info.plist entry or AppDelegate setup). The Android build injects
the key from `local.properties`; the iOS build currently has no equivalent
key-injection step, so the map will not render until that is configured.

## Implemented native bridges

| Channel | iOS implementation |
| --- | --- |
| `com.leywin.wakepoint/geofencing` | `CLLocationManager` region monitoring for one arrival region (`wakepoint_arrival`) and an optional approach region (`wakepoint_approach`). Registration is idempotent, requires Always authorization, and returns typed errors (`BACKGROUND_LOCATION_REQUIRED`, `LOCATION_REQUIRED`, `MONITORING_UNAVAILABLE`, `INVALID_ARGUMENTS`). Arrival/approach events are persisted in `UserDefaults` and replayed through `consumePendingEvent` after a cold start; `clearPendingEvent` acknowledges a live delivery so it cannot replay. Re-registration deliberately **keeps** a pending event that belongs to the trip being restored. `status` reports the live authorization, monitored region count and last native event for Diagnostics. An authorization upgrade to Always re-registers the persisted regions. |
| `com.leywin.wakepoint/deeplinks` | `SceneDelegate` captures cold-start and foreground URLs; `getInitialLink` returns the cold-start link once and later links arrive as `deepLink` events. |
| `com.leywin.wakepoint/live_activity` | Reports `isSupported == false` and treats start/update/end as presentation-only no-ops. No ActivityKit Widget Extension target exists. |
| `com.leywin.wakepoint/widget` | Not registered. The Dart `WidgetService` catches `MissingPluginException`; iOS has no home-screen widget. |
| `com.leywin.wakepoint/tone` | Not implemented. The Dart alarm falls back to vibration and logs the failure. The in-app sound picker is hidden on iOS so the UI does not promise playback that does not exist. |

Arrival notifications are scheduled natively with `UNUserNotificationCenter`
using a normal notification sound and the `wakepoint_alarm` category. They do
**not** use critical alerts. The category (and its "Stop trip" action) is now
registered in `didFinishLaunchingWithOptions`, so it exists even if a region
event wakes the app before Flutter initializes.

## What still does not work

- **No native alarm audio on iOS.** Foreground alarms vibrate; background
  arrivals rely on the notification sound chosen by the user in iOS Settings.
  The Android ringtone/alarm tone bridge has no iOS equivalent yet.
- **No full-screen alarm over the lock screen.** iOS has no full-screen-intent
  equivalent.
- **No Live Activity / Dynamic Island presentation.** The Dart layer degrades
  to "unsupported" rather than faking one.
- **No home-screen widget.**
- **No iOS build verification.** Do not ship based on an untested build.
- **Route breadcrumbs are foreground-only.** The Dart location stream stops
  when the app is suspended; geofence arrival alerts still work. Android has
  the same foreground-only breadcrumb limitation.

Additional iOS platform constraints that the implementation accounts for:

- Background location requires **Always** access. iOS often grants "While
  Using" first and only offers "Always" later in Settings, so the flow cannot
  assume one prompt is enough. The bridge requests Always and returns
  `BACKGROUND_LOCATION_REQUIRED` when it is still missing.
- `CLLocationManager` region monitoring is limited (about 20 regions per app),
  has a practical minimum radius around 100 m, and can be delayed by Low Power
  Mode. Arrival alerts are best-effort.
- iOS suspends apps in the background and does **not** relaunch them for region
  events after the user force-quits the app. Events that arrive while the app is
  suspended are handled natively and replayed to Dart on the next launch.
- Notification sounds are capped (about 30 seconds) and the app cannot take
  over the screen. Critical alerts that bypass silent mode/mute require a
  special Apple entitlement and are not used.
- If remote push is added later, add the Push Notifications capability, an
  APNs entitlement/backend and the `remote-notification` background mode;
  nothing in the app currently uses remote push.

## Verification status (updated)

`docs/IOS_DEVICE_TESTING.md` is the checklist for the iPhone 13 mini. It also
documents the Linux build path. Nothing in it has been run yet; the Swift and
project changes in this branch remain **statically reviewed only**.

## Suggested next steps for iOS support

1. Build the Runner target in Xcode on macOS, fix any Swift compile issues, and
   test on a simulator plus a physical device.
2. Add native alarm audio through an appropriate `AVAudioSession` configuration
   (and either a bundled tone or a generated audio buffer), then re-enable the
   sound picker on iOS when it is real.
3. Add a manual integration check for: Always authorization, region entry while
   backgrounded, cold-start pending-event replay, deep links, notification
   actions, and Low Power Mode behaviour.
4. Create a Widget Extension target in Xcode if a Live Activity is desired;
   keep the existing channel contract (`isSupported`, `start`, `update`, `end`)
   and implement it only when the extension exists.
5. Configure signing, capabilities, and (if used) APNs before shipping.

## Building on Linux with the Maps key

The Google Maps iOS SDK aborts the process when a map view is created before
`GMSServices.provideAPIKey`. `AppDelegate` now reads `GMSApiKey` from
Info.plist and calls `provideAPIKey` before plugins register. The value is
injected from an untracked xcconfig so no secret enters git.

Use the project wrapper instead of calling the pipeline directly:

```sh
GOOGLE_MAPS_API_KEY=... tool/build_ipa.sh
# or rely on google.maps.api.key in android/local.properties
```

It writes `ios/Flutter/GoogleMaps.generated.xcconfig` for the duration of the
build, removes it afterwards, archives the previous IPA, verifies the packaged
Info.plist and prints the versioned artifact path. Builds made without the key
still launch: MapWidget shows "Map unavailable" instead of opening a platform
view. A device diagnostic can confirm the state in Settings → Diagnostics →
Map services.

## Reading diagnostics without Xcode

Diagnostics are capped at 400 redacted lines and persisted in
SharedPreferences. Open the in-app Diagnostics screen to read them, use
"Share diagnostic log" to export the text file, or collect the iOS crash report
from Settings → Privacy & Security → Analytics & Improvements → Analytics Data
(search for WakePoint). Dart hooks cannot capture native process termination,
so the last persisted breadcrumb identifies the operation in progress.
