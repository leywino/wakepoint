import CoreLocation
import Flutter
import GoogleMaps
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let geofenceBridge = GeofenceBridge()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    AppDelegate.registerNotificationCategories()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Register the arrival category natively so its action exists even when a
  /// region event wakes the app before Flutter (and therefore
  /// flutter_local_notifications) has initialized.
  private static func registerNotificationCategories() {
    let stop = UNNotificationAction(
      identifier: "STOP_TRACKING",
      title: "Stop trip",
      options: [.foreground]
    )
    let alarm = UNNotificationCategory(
      identifier: "wakepoint_alarm",
      actions: [stop],
      intentIdentifiers: [],
      options: []
    )
    UNUserNotificationCenter.current().setNotificationCategories([alarm])
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // Must run before Google Maps registers its platform view factory.
    let mapsConfigured = AppDelegate.configureGoogleMaps()
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    let mapsChannel = FlutterMethodChannel(
      name: "com.leywin.wakepoint/maps",
      binaryMessenger: messenger
    )
    mapsChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "isConfigured":
        result(mapsConfigured)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    geofenceBridge.attach(messenger: messenger)

    let deepLinkChannel = FlutterMethodChannel(
      name: "com.leywin.wakepoint/deeplinks",
      binaryMessenger: messenger
    )
    DeepLinkRouter.shared.attach(channel: deepLinkChannel)
    deepLinkChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "getInitialLink":
        result(DeepLinkRouter.shared.consumeInitial())
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // WakePoint does not ship an ActivityKit Widget Extension target. Rather
    // than pretending a Live Activity exists, report it as unsupported. The
    // Dart side treats this as an optional presentation layer only.
    let liveActivityChannel = FlutterMethodChannel(
      name: "com.leywin.wakepoint/live_activity",
      binaryMessenger: messenger
    )
    liveActivityChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "isSupported":
        result(false)
      default:
        // start/update/end are accepted but do nothing without a widget
        // extension. Tracking never depends on this channel.
        result(nil)
      }
    }
  }

  /// Reads the key injected at build time (`GMSApiKey` in Info.plist) and
  /// initializes the Maps SDK. Without this the SDK terminates the process
  /// when the first map platform view is created. Never log the key itself.
  private static func configureGoogleMaps() -> Bool {
    let raw = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? ""
    let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !key.isEmpty, !key.hasPrefix("$(") else {
      NSLog("WakePoint: Google Maps API key is missing; map views disabled.")
      return false
    }
    GMSServices.provideAPIKey(key)
    NSLog("WakePoint: Google Maps SDK initialized.")
    return true
  }
}

// MARK: - Deep links

/// Shared cold-start/foreground deep-link router. The Flutter side asks for a
/// stored initial link once and then receives `deepLink` calls afterwards.
final class DeepLinkRouter {
  static let shared = DeepLinkRouter()

  private var initialLink: String?
  private var channel: FlutterMethodChannel?

  func attach(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  func capture(_ url: URL) {
    let value = url.absoluteString
    if channel == nil {
      if initialLink == nil {
        initialLink = value
      }
    } else {
      channel?.invokeMethod("deepLink", arguments: value)
    }
  }

  func consumeInitial() -> String? {
    defer { initialLink = nil }
    return initialLink
  }
}

// MARK: - Core Location geofencing

/// Core Location region monitoring plus local notification delivery.
///
/// This is intentionally the iOS equivalent of the Android geofencing channel:
/// a single arrival region and an optional approach region, a persisted active
/// specification, and a pending-event queue for cold starts. Region monitoring
/// is best-effort and can be delayed by Low Power Mode or a force-quit app.
final class GeofenceBridge: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var channel: FlutterMethodChannel?

  private let arrivalIdentifier = "wakepoint_arrival"
  private let approachIdentifier = "wakepoint_approach"
  private let defaults = UserDefaults.standard
  private let pendingKey = "wakepoint_ios_pending_event"
  private let specKey = "wakepoint_ios_active_spec"
  private let lastEventKey = "wakepoint_ios_last_event_at"

  override init() {
    super.init()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
  }

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.leywin.wakepoint/geofencing",
      binaryMessenger: messenger
    )
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "UNAVAILABLE", message: "Geofencing is unavailable.", details: nil))
        return
      }
      switch call.method {
      case "register":
        self.register(call: call, result: result)
      case "remove":
        self.remove(result: result)
      case "consumePendingEvent":
        result(self.consumePendingEvent())
      case "clearPendingEvent":
        self.defaults.removeObject(forKey: self.pendingKey)
        result(nil)
      case "status":
        self.reportStatus(result: result)
      case "canUseFullScreenIntent":
        // iOS has no full-screen intent concept. Returning false keeps the
        // capability honest; the Dart side only enforces this on Android.
        result(false)
      case "openAlarmPresentationSettings":
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        result(nil)
      case "capability":
        result([
          "supported": CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self),
          "fullScreenIntentSupported": false,
          "maxMonitoredRegions": 20,
          "minimumRadiusMeters": 100.0,
          "authorizationStatus": self.manager.authorizationStatus.rawValue,
        ])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func register(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
          let name = arguments["name"] as? String,
          let tripId = arguments["tripId"] as? String,
          let latitude = arguments["latitude"] as? Double,
          let longitude = arguments["longitude"] as? Double
    else {
      result(FlutterError(code: "INVALID_ARGUMENTS", message: "A destination is required.", details: nil))
      return
    }
    let arrivalRadius = max((arguments["arrivalRadius"] as? Double) ?? 150.0, 100.0)
    let approachRadius = (arguments["approachRadius"] as? Double) ?? 0.0

    guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else {
      result(FlutterError(code: "MONITORING_UNAVAILABLE", message: "Region monitoring is unavailable on this device.", details: nil))
      return
    }

    switch manager.authorizationStatus {
    case .authorizedAlways:
      break
    case .notDetermined:
      manager.requestAlwaysAuthorization()
      result(FlutterError(code: "BACKGROUND_LOCATION_REQUIRED", message: "Allow location access, then choose Always.", details: nil))
      return
    case .authorizedWhenInUse:
      manager.requestAlwaysAuthorization()
      result(FlutterError(code: "BACKGROUND_LOCATION_REQUIRED", message: "Choose Always for location access so WakePoint can monitor your stop.", details: nil))
      return
    default:
      result(FlutterError(code: "LOCATION_REQUIRED", message: "Allow location access to monitor your destination.", details: nil))
      return
    }

    let spec: [String: Any] = [
      "name": name,
      "tripId": tripId,
      "latitude": latitude,
      "longitude": longitude,
      "arrivalRadius": arrivalRadius,
      "approachRadius": approachRadius,
    ]
    applyRegions(from: spec)
    defaults.set(spec, forKey: specKey)

    // Restoration re-registers before Dart reads the pending event. Keep an
    // arrival that belongs to this trip; drop only another trip's leftovers.
    if let pending = defaults.dictionary(forKey: pendingKey),
       let pendingTrip = pending["tripId"] as? String,
       pendingTrip != tripId {
      defaults.removeObject(forKey: pendingKey)
    }
    result(nil)
  }

  /// Starts (or restarts) the arrival and optional approach regions for a
  /// persisted specification. Safe to call repeatedly.
  private func applyRegions(from spec: [String: Any]) {
    guard let latitude = spec["latitude"] as? Double,
          let longitude = spec["longitude"] as? Double
    else { return }
    let arrivalRadius = max((spec["arrivalRadius"] as? Double) ?? 150.0, 100.0)
    let approachRadius = (spec["approachRadius"] as? Double) ?? 0.0
    let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)

    stopAllRegions()

    let arrival = CLCircularRegion(
      center: center,
      radius: arrivalRadius,
      identifier: arrivalIdentifier
    )
    arrival.notifyOnEntry = true
    arrival.notifyOnExit = false
    manager.startMonitoring(for: arrival)

    if approachRadius > arrivalRadius {
      let approach = CLCircularRegion(
        center: center,
        radius: approachRadius,
        identifier: approachIdentifier
      )
      approach.notifyOnEntry = true
      approach.notifyOnExit = true
      manager.startMonitoring(for: approach)
    }
  }

  private func remove(result: @escaping FlutterResult) {
    stopAllRegions()
    defaults.removeObject(forKey: specKey)
    defaults.removeObject(forKey: pendingKey)
    result(nil)
  }

  private func stopAllRegions() {
    for region in manager.monitoredRegions {
      if region.identifier == arrivalIdentifier || region.identifier == approachIdentifier {
        manager.stopMonitoring(for: region)
      }
    }
    UNUserNotificationCenter.current().removePendingNotificationRequests(
      withIdentifiers: [arrivalIdentifier, approachIdentifier]
    )
    UNUserNotificationCenter.current().removeDeliveredNotifications(
      withIdentifiers: [arrivalIdentifier, approachIdentifier]
    )
  }

  /// Reports the live registration state for diagnostics.
  private func reportStatus(result: @escaping FlutterResult) {
    let spec = defaults.dictionary(forKey: specKey)
    let arrivalMonitored = manager.monitoredRegions.contains {
      $0.identifier == arrivalIdentifier
    }
    let authorization: String
    switch manager.authorizationStatus {
    case .authorizedAlways: authorization = "always"
    case .authorizedWhenInUse: authorization = "whileInUse"
    case .denied: authorization = "denied"
    case .restricted: authorization = "restricted"
    case .notDetermined: authorization = "notDetermined"
    @unknown default: authorization = "unknown"
    }
    var payload: [String: Any] = [
      "registered": arrivalMonitored,
      "authorizationStatus": authorization,
      "monitoredRegions": manager.monitoredRegions.count,
      "fullScreenIntentAllowed": false,
    ]
    if let spec { payload["tripId"] = spec["tripId"]
      payload["destinationName"] = spec["name"]
      payload["arrivalRadiusMeters"] = spec["arrivalRadius"]
    }
    if let lastEvent = defaults.object(forKey: lastEventKey) as? Double {
      payload["lastEventAt"] = Int(lastEvent)
    }
    // Notification authorization is asynchronous on iOS.
    UNUserNotificationCenter.current().getNotificationSettings { settings in
      DispatchQueue.main.async {
        payload["notificationsEnabled"] =
          settings.authorizationStatus == .authorized ||
          settings.authorizationStatus == .provisional
        result(payload)
      }
    }
  }

  private func consumePendingEvent() -> [String: Any]? {
    guard let event = defaults.dictionary(forKey: pendingKey) else { return nil }
    defaults.removeObject(forKey: pendingKey)
    return event
  }

  /// Region monitoring survives app termination but not a permission change.
  /// When the user upgrades from "While Using" to "Always", restore the
  /// persisted regions instead of leaving a "tracking" trip with no monitor.
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard manager.authorizationStatus == .authorizedAlways,
          let spec = defaults.dictionary(forKey: specKey)
    else { return }
    let monitored = manager.monitoredRegions.contains {
      $0.identifier == arrivalIdentifier
    }
    if !monitored {
      applyRegions(from: spec)
    }
  }

  func locationManager(
    _ manager: CLLocationManager,
    monitoringDidFailFor region: CLRegion?,
    withError error: Error
  ) {
    NSLog(
      "WakePoint: region monitoring failed for " +
        "\(region?.identifier ?? "unknown"): \(error.localizedDescription)"
    )
  }

  func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
    guard let spec = defaults.dictionary(forKey: specKey) else {
      // Stale registration after the trip was stopped; clean it up.
      manager.stopMonitoring(for: region)
      return
    }
    let name = spec["name"] as? String ?? "your destination"
    let tripId = spec["tripId"] as? String ?? ""

    if region.identifier == approachIdentifier {
      let event: [String: Any] = [
        "type": "approach",
        "name": name,
        "tripId": tripId,
        "timestamp": Int(Date().timeIntervalSince1970 * 1000),
      ]
      deliver(event)
      showNotification(
        identifier: approachIdentifier,
        title: "Approaching \(name)",
        body: "WakePoint will alert you when you reach your destination."
      )
    } else if region.identifier == arrivalIdentifier {
      let event: [String: Any] = [
        "type": "arrival",
        "name": name,
        "tripId": tripId,
        "timestamp": Int(Date().timeIntervalSince1970 * 1000),
      ]
      deliver(event)
      showNotification(
        identifier: arrivalIdentifier,
        title: "Arrived at \(name)",
        body: "Your destination is here.",
        isAlarm: true
      )
    }
  }

  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
    if region.identifier == approachIdentifier {
      UNUserNotificationCenter.current().removeDeliveredNotifications(
        withIdentifiers: [approachIdentifier]
      )
    }
  }

  private func deliver(_ event: [String: Any]) {
    // Always persist the event so a cold start can replay it, then push to a
    // live Flutter engine when one is attached.
    defaults.set(event, forKey: pendingKey)
    defaults.set(Date().timeIntervalSince1970 * 1000, forKey: lastEventKey)
    channel?.invokeMethod("geofenceEvent", arguments: event)
  }

  private func showNotification(
    identifier: String,
    title: String,
    body: String,
    isAlarm: Bool = false
  ) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    // WakePoint uses a normal notification sound. Critical alerts require a
    // separate Apple entitlement and are not claimed here.
    content.sound = .default
    content.categoryIdentifier = isAlarm ? "wakepoint_alarm" : "wakepoint_approach"
    content.interruptionLevel = .active
    let request = UNNotificationRequest(
      identifier: identifier,
      content: content,
      trigger: nil
    )
    UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
  }
}
