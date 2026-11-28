# iOS device testing (iPhone 13 mini, Linux workstation)

This checklist is for verifying the **actual** iOS build. Nothing in this
document has been executed by the project author: the development machine is
Linux with no Mac and no Xcode. The Swift code has only been statically
reviewed. Treat "expected" as the design intent to be confirmed, not as a
result.

## 0. What can and cannot be verified here

| Claim | Status |
| --- | --- |
| Swift compiles | **Unverified on this machine.** Only the external macOS pipeline or CI's `macos-latest` job can prove it. |
| `flutter build ios --debug --no-codesign` | Cannot run on Linux. |
| Region monitoring on a physical iPhone | Not testable here; requires the device. |
| Alarm-style full-screen presentation | **Not available on iOS by design.** |
| Notification sound while muted | **Not available** without a critical-alert entitlement (not used). |

Do not mark the iOS target "verified" because an IPA was produced. A packaged
binary proves the pipeline ran, not that the app behaves.

## 1. Build the IPA from Linux

```sh
flutter pub get
export GOOGLE_MAPS_API_KEY='<your iOS Maps SDK key>'
tool/build_ipa.sh
```

Or rely on the key already in `android/local.properties`:

```properties
google.maps.api.key=AIza...
```

The wrapper:

- writes `ios/Flutter/GoogleMaps.generated.xcconfig` for the build duration and
  deletes it afterwards (no secret enters git);
- refuses the placeholder `BUILD_VERIFICATION_ONLY`;
- archives the previous IPA;
- verifies `GMSApiKey`, version and build number inside the packaged
  `Info.plist`;
- prints the artifact path, SHA-256 and size.

Expected output ends with:

```
bundle id: com.leywin.wakepoint
version:   0.7.1 (10)
maps key:  configured (NN chars)
ipa:       <repo>/build/ios-linux/wakepoint-0.7.1+10-<sha>.ipa
```

If the pipeline reports a Swift or CocoaPods error, stop: the build is not
usable and no device test below is meaningful.

### Signing options for a personal iPhone 13 mini

The IPA from the pipeline is unsigned. Choose one:

1. **Free Apple ID (7-day builds).** Install Sideloadly or AltStore on
   Windows/macOS, sign the IPA with your Apple ID, install over USB. The app
   expires after 7 days and must be re-signed. Background location permission
   survives re-signing, but reinstall may reset it — re-check step 4.
2. **Apple Developer Program + TestFlight.** Upload from a Mac (or a CI macOS
   runner) with an App Store Connect API key. Most reliable and does not
   expire weekly.
3. **`ideviceinstaller` on Linux** (`libimobiledevice`) for an already-signed
   IPA. It cannot sign for you.

After installing, enable **Developer Mode** on iOS 16+ (Settings → Privacy &
Security → Developer Mode), then trust the developer certificate in Settings →
General → VPN & Device Management.

## 2. Before the first run

On the iPhone:

- Settings → Privacy & Security → Location Services → **on**.
- Settings → Privacy & Security → Analytics & Improvements → Share iPhone
  Analytics → on (only needed if you want crash reports).
- Disable Low Power Mode for the geofence tests. iOS delays region monitoring
  under Low Power Mode.
- Note the device is an iPhone 13 mini (iOS 15+). Region monitoring is
  best-effort on every iPhone.

## 3. Test matrix

For each case record: pass / fail / blocked, the time, and the relevant
Diagnostics screen values (registered, authorization, monitored regions,
last native event). Diagnostics is under Settings → Diagnostics.

### 3.1 Fresh install and first launch

1. Uninstall any previous WakePoint build.
2. Install the IPA.
3. Launch.

**Expected:** onboarding appears once; no crash; no map is created before an
API key is confirmed.

**Check:** Diagnostics → Map services shows `configured` (or the map widget
shows "Map unavailable" without crashing if the key was omitted).

### 3.2 Location permission flow

1. Complete onboarding; when asked, choose **Allow While Using App** first.
2. Start a trip.

**Expected:** the app explains that **Always** is required, and iOS shows the
second-stage prompt or sends you to Settings. Registration must **not** claim
success while authorization is only "While Using".

3. Change to **Always** in Settings and return to the app.

**Expected:** the trip re-registers without needing a manual stop/start;
Diagnostics updates authorization to `always` and `Registered` becomes true.

**Limitation:** iOS may not offer "Always" in the first prompt. This is normal.

### 3.3 Notification permission

1. When prompted, allow notifications.
2. Deny it on a second install and start a trip.

**Expected (allowed):** arrival and approach notifications appear.
**Expected (denied):** the trip can start, but Diagnostics shows
`Notifications enabled: false`. Background arrival cannot visibly alert the
user without notification permission, so the user must be told.

### 3.4 Map and place search

1. Open Add destination.
2. Pan/zoom the map.
3. Type a city, then a street.

**Expected:** map renders with the injected key; suggestions debounce and
cancel stale requests; empty results show "No matches"; a bad key shows
"Search is unavailable right now." with Retry (it must not crash).

**Limitation:** place search is the only network call. Offline shows the
error state, not cached results.

### 3.5 Add a destination

1. Search and select a place, or long-press the map.
2. Name it and save.

**Expected:** it appears on Home with the chosen radius/transport mode. Nothing
is monitored yet.

### 3.6 Start a trip

1. Select the destination.
2. Tap **Start trip**.

**Expected:** one geofence registration; persistent notification is **not**
shown on iOS (by design); Diagnostics → Registration shows `registered: true`
with the destination name.

**If you are already inside the radius:** the app refuses to start and says so.
Move away first (or pick a distant destination) to test arrival.

### 3.7 Background the app

1. Start a trip, then press Home / lock the screen.
2. Leave it for several minutes.

**Expected:** the app is suspended; the trip remains active; no continuous GPS
banner is required (region monitoring is system-managed).

**Limitation:** iOS may terminate the app under memory pressure. Region events
should still relaunch it **unless the user force-quit it**.

### 3.8 Simulated region entry (optional)

The iOS Simulator's region monitoring is unreliable, and a physical device
cannot be "teleported" without Xcode. If you have access to a Mac:

1. Run the app from Xcode on the device.
2. Use Debug → Simulate Location with a GPX file that ends inside the radius.

**Expected:** `didEnterRegion` fires, the notification posts, and on next
foreground `geofenceEvent` reaches Dart.

**Do not count this as hardware verification.** It exercises the code path but
not the radio/GPS behaviour.

### 3.9 Real geofence entry

1. Start a trip with the destination ~1–2 km away.
2. Travel toward it (walk/drive). Keep the app backgrounded.
3. Cross into the arrival radius (default 150 m).

**Expected:** within a few minutes, an "Arrived at <name>" notification with
the default sound. Opening the notification shows the alarm screen. Diagnostics
→ Last native event updates.

**Limitations:**

- Latency is minutes, not seconds, and worse under Low Power Mode.
- If notifications are muted or the device is in silent mode, there is no
  critical alert.
- The app cannot take over the screen like Android's full-screen intent.

### 3.10 Notification actions

1. While the arrival notification is visible, long-press or pull it down.
2. Tap **Stop trip**.

**Expected:** the app opens and stops the trip; history records
`alarmTriggered`.

**Limitation:** the action is registered natively at launch and by
`flutter_local_notifications`. If the category was not yet registered (very
first cold launch), iOS may simply open the app instead of showing actions.

### 3.11 Snooze

1. On the alarm screen tap **Snooze 5 min**.
2. Background the app.

**Expected:** the native arrival notification is removed, a new local
notification is scheduled, tracking continues, and the alarm re-presents when
the app is next foregrounded after the snooze expires.

**Limitation:** iOS does not guarantee exact delivery; the notification may be
delayed. There is no in-app alarm audio while suspended.

### 3.12 Dismiss (stop)

1. Tap **Stop alarm**.

**Expected:** audio/vibration stop, geofence removed, notification cleared,
trip completed with `alarmTriggered`, history entry written once.

### 3.13 Application termination

1. Start a trip.
2. Open the app switcher and swipe WakePoint away (**force quit**).

**Expected:** iOS **will not** relaunch the app for region events after a
force quit. No arrival alert will fire. This is an OS rule, not a bug.

3. Repeat using a system termination (let iOS reclaim memory) instead.

**Expected (system termination only):** region events relaunch the app in the
background; the notification is delivered natively.

### 3.14 Relaunch and pending-event restoration

1. With a trip active, simulate or trigger an arrival while the app is
   terminated by the system.
2. Do not tap the notification. Launch the app manually.

**Expected:** the alarm screen appears; Diagnostics shows the trip active; the
pending event is consumed exactly once (relaunch again → no second alarm).

### 3.15 Deep links

With a saved destination id:

```sh
# On a Mac, or via a QR code / Notes link on the device:
xcrun simctl openurl booted "wakepoint://start?locationId=<id>"
```

On device, open the `wakepoint://start?locationId=<id>` link from Safari or a
shortcut.

**Expected:** the destination is selected and tracking starts (or a clear
message if a different trip is active / the id is unknown).

`wakepoint://stop` stops the active trip.

### 3.16 Permission revocation during a trip

1. Start a trip.
2. Settings → Privacy → Location Services → WakePoint → **Never**.

**Expected:** the app cannot monitor; returning to the app should surface a
clear failure rather than "tracking". Stop the trip and grant permission again
to recover.

### 3.17 Destination deleted or edited during a trip

1. Start a trip.
2. Edit the destination's map pin and save.

**Expected:** the geofence re-registers with the new coordinates (Diagnostics
shows the new registration; no restart needed).

3. Delete the destination.

**Expected:** the trip stops and is recorded as cancelled.

### 3.18 Device restart

1. Start a trip.
2. Restart the iPhone without opening WakePoint.
3. Move into the radius.

**Expected:** iOS restores region monitoring at the system level; an arrival can
be delivered while the app is not open (subject to the force-quit rule above).

4. Open WakePoint afterwards.

**Expected:** the trip is still shown as active and Diagnostics shows
registered.

### 3.19 Background reliability signals

While a trip is active, record from Diagnostics:

- Location authorization
- Registered (true/false) and monitored region count
- Notifications enabled
- Last native event
- Last location fix
- Storage schema and last migration

If "Registered" is false while Home says "Tracking", stop and restart the trip
and file a bug with the Diagnostics report (Share diagnostic log).

### 3.20 Backup and restore

1. Create a destination and a completed trip.
2. Data & backup → Export JSON → save to Files.
3. Uninstall/reinstall.
4. Import the backup → Merge.

**Expected:** destinations and trips return; duplicates are skipped; replacing
is an explicit choice; importing while a trip is active is refused.

### 3.21 Dark mode, Dynamic Type, VoiceOver

1. Enable Dark Mode and a large Dynamic Type size.
2. Navigate Home, Add destination, Alarm, Settings, Trip detail.

**Expected:** no overflow, readable contrast, controls reachable. VoiceOver
announces the alarm headline as a live region; map previews have labels.

## 4. Collecting evidence

For every failure capture:

1. Diagnostics → **Share diagnostic log** (redacted, capped at 400 lines).
2. iPhone Analytics crash report: Settings → Privacy & Security → Analytics &
   Improvements → Analytics Data → search "WakePoint".
3. The exact time and what you did.

Dart cannot capture native process termination; the last persisted breadcrumb
identifies the operation that was in progress.

## 5. Known iOS limits (repeat these honestly in any bug report)

- No full-screen alarm over the lock screen.
- No native alarm audio while suspended; notification sound only.
- Force-quit apps are never relaunched for region events.
- Region monitoring is best-effort, delayed by Low Power Mode, capped at
  ~20 regions, with a practical minimum radius near 100 m.
- No Live Activity or home-screen widget.
- Deep links are unauthenticated but can only start a saved destination.
