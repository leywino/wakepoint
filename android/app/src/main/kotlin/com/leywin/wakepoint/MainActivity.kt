package com.leywin.wakepoint

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.NotificationManagerCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private var ringtone: Ringtone? = null
    private var geofenceChannel: MethodChannel? = null
    private var deepLinkChannel: MethodChannel? = null
    private var initialDeepLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        initialDeepLink = intent?.dataString
        showAlarmOverLockScreen(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARMCHANNEL)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                if (call.method == "startAlarm") {
                    val intent = Intent(this, AlarmActivity::class.java)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RINGTONECHANNEL)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "playTone" -> {
                        val type = call.argument<String>("type") ?: "ringtone"
                        playTone(type, result)
                    }
                    "stopTone" -> stopTone(result)
                    else -> result.notImplemented()
                }
            }

        geofenceChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GEOFENCE_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "register" -> registerGeofences(call, result)
                    "remove" -> removeGeofences(result)
                    "consumePendingEvent" -> consumePendingEvent(result)
                    "canUseFullScreenIntent" -> {
                        result.success(hasAlarmPresentationAccess())
                    }
                    "openAlarmPresentationSettings" -> {
                        openAlarmPresentationSettings()
                        result.success(null)
                    }
                    "capability" -> result.success(geofenceCapability())
                    "status" -> result.success(geofenceStatus())
                    "clearPendingEvent" -> {
                        getSharedPreferences(
                            GeofenceBroadcastReceiver.PREFS_NAME,
                            MODE_PRIVATE,
                        ).edit()
                            .remove(GeofenceBroadcastReceiver.PENDING_EVENT_KEY)
                            .apply()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        deepLinkChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEEPLINK_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> {
                        result.success(initialDeepLink)
                        initialDeepLink = null
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WIDGET_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val prefs = getSharedPreferences(
                        WakePointWidgetProvider.PREFS_NAME,
                        MODE_PRIVATE,
                    )
                    prefs.edit()
                        .putBoolean(
                            WakePointWidgetProvider.KEY_TRACKING,
                            call.argument<Boolean>("isTracking") ?: false,
                        )
                        .putString(
                            WakePointWidgetProvider.KEY_DESTINATION,
                            call.argument<String>("destinationName"),
                        )
                        .putString(
                            WakePointWidgetProvider.KEY_TRIP_ID,
                            call.argument<String>("tripId"),
                        )
                        .putString(
                            WakePointWidgetProvider.KEY_DISTANCE,
                            call.argument<Double>("distanceMeters")?.toString(),
                        )
                        .putLong(
                            WakePointWidgetProvider.KEY_UPDATED_AT,
                            call.argument<Long>("updatedAt")
                                ?: System.currentTimeMillis(),
                        )
                        .putBoolean(
                            WakePointWidgetProvider.KEY_APPROACHING,
                            call.argument<Boolean>("isApproaching") ?: false,
                        )
                        .apply()
                    WakePointWidgetProvider.updateAll(this)
                    result.success(null)
                }
                "clear" -> {
                    getSharedPreferences(
                        WakePointWidgetProvider.PREFS_NAME,
                        MODE_PRIVATE,
                    ).edit().clear().apply()
                    WakePointWidgetProvider.updateAll(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        showAlarmOverLockScreen(intent)
        val deepLink = intent.dataString
        if (deepLink != null) {
            val channel = deepLinkChannel
            if (channel != null) {
                channel.invokeMethod("deepLink", deepLink)
            } else {
                // The activity exists but its Flutter engine is not attached
                // yet; keep the link for the upcoming getInitialLink call.
                initialDeepLink = deepLink
            }
        }
        val eventType = intent.getStringExtra(GeofenceBroadcastReceiver.EXTRA_EVENT_TYPE)
        if (eventType != null) {
            geofenceChannel?.invokeMethod(
                "geofenceEvent",
                mapOf(
                    "type" to eventType,
                    "name" to intent.getStringExtra(GeofenceBroadcastReceiver.EXTRA_LOCATION_NAME),
                    "tripId" to intent.getStringExtra(GeofenceBroadcastReceiver.EXTRA_TRIP_ID),
                    "timestamp" to intent.getLongExtra(
                        GeofenceBroadcastReceiver.EXTRA_EVENT_TIMESTAMP,
                        System.currentTimeMillis(),
                    ),
                ),
            )
        }
    }

    private fun showAlarmOverLockScreen(intent: Intent?) {
    if (intent?.getStringExtra(GeofenceBroadcastReceiver.EXTRA_EVENT_TYPE) != "arrival") {
        return
    }

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
        setShowWhenLocked(true)
        setTurnScreenOn(true)
    } else {
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )
    }

    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
}

    private fun hasAlarmPresentationAccess(): Boolean {
        val notificationManager = getSystemService(android.app.NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                android.app.NotificationChannel(
                    GeofenceBroadcastReceiver.ALARM_CHANNEL,
                    "Destination alarm",
                    android.app.NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }
        val channelEnabled = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            (notificationManager.getNotificationChannel(
                GeofenceBroadcastReceiver.ALARM_CHANNEL,
            )?.importance ?: android.app.NotificationManager.IMPORTANCE_NONE) >=
            android.app.NotificationManager.IMPORTANCE_HIGH
        val fullScreenAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            notificationManager.canUseFullScreenIntent()
        return channelEnabled && fullScreenAllowed &&
            NotificationManagerCompat.from(this).areNotificationsEnabled()
    }

    private fun openAlarmPresentationSettings() {
        val notificationManager = getSystemService(android.app.NotificationManager::class.java)
        val fullScreenAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            notificationManager.canUseFullScreenIntent()
        val notificationsEnabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
        val settingsIntent = when {
            !fullScreenAllowed && Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE ->
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                    data = android.net.Uri.parse("package:$packageName")
                }
            !notificationsEnabled -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O ->
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    putExtra(Settings.EXTRA_CHANNEL_ID, GeofenceBroadcastReceiver.ALARM_CHANNEL)
                }
            else -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        }
        startActivity(settingsIntent)
    }

    private fun registerGeofences(call: MethodCall, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            checkSelfPermission(android.Manifest.permission.ACCESS_BACKGROUND_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            result.error("BACKGROUND_LOCATION_REQUIRED", "Allow background location to monitor your destination.", null)
            return
        }
        if (checkSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            result.error("LOCATION_REQUIRED", "Allow precise location to monitor your destination.", null)
            return
        }

        val name = call.argument<String>("name") ?: "your destination"
        val tripId = call.argument<String>("tripId") ?: ""
        val latitude = call.argument<Double>("latitude") ?: run {
            result.error("INVALID_LOCATION", "A destination latitude is required.", null)
            return
        }
        val longitude = call.argument<Double>("longitude") ?: run {
            result.error("INVALID_LOCATION", "A destination longitude is required.", null)
            return
        }
        val arrivalRadius = (call.argument<Double>("arrivalRadius") ?: 150.0)
            .coerceAtLeast(100.0)
        val approachRadius = call.argument<Double>("approachRadius") ?: 0.0

        val geofences = mutableListOf(
            createGeofence(GeofenceBroadcastReceiver.ARRIVAL_ID, latitude, longitude, arrivalRadius.toFloat()),
        )
        if (approachRadius > arrivalRadius) {
            geofences.add(
                createGeofence(
                    GeofenceBroadcastReceiver.APPROACH_ID,
                    latitude,
                    longitude,
                    approachRadius.toFloat(),
                ),
            )
        }

        val request = GeofencingRequest.Builder()
            .setInitialTrigger(GeofencingRequest.INITIAL_TRIGGER_ENTER)
            .addGeofences(geofences)
            .build()
        val prefs = getSharedPreferences(GeofenceBroadcastReceiver.PREFS_NAME, MODE_PRIVATE)
        NotificationManagerCompat.from(this)
            .cancel(GeofenceBroadcastReceiver.APPROACH_NOTIFICATION_ID)
        val spec = JSONObject()
            .put("name", name)
            .put("tripId", tripId)
            .put("latitude", latitude)
            .put("longitude", longitude)
            .put("arrivalRadius", arrivalRadius)
            .put("approachRadius", approachRadius)

        LocationServices.getGeofencingClient(this)
            .removeGeofences(listOf(GeofenceBroadcastReceiver.ARRIVAL_ID, GeofenceBroadcastReceiver.APPROACH_ID))
            .addOnCompleteListener {
                LocationServices.getGeofencingClient(this)
                    .addGeofences(request, geofencePendingIntent())
                    .addOnSuccessListener {
                        prefs.edit()
                            .putString(GeofenceBroadcastReceiver.ACTIVE_NAME_KEY, name)
                            .putString(GeofenceBroadcastReceiver.ACTIVE_ID_KEY, tripId)
                            .putString(GeofenceBroadcastReceiver.ACTIVE_SPEC_KEY, spec.toString())
                            .apply()

                        // Restoration calls `register` again before Dart reads
                        // the pending event. Never delete an arrival that belongs
                        // to the trip being restored; only reset state that
                        // belongs to a different trip.
                        val pendingTripId = pendingTripId(prefs)
                        if (pendingTripId != null && pendingTripId != tripId) {
                            prefs.edit()
                                .remove(GeofenceBroadcastReceiver.PENDING_EVENT_KEY)
                                .apply()
                        }
                        val lastAlarmTrip = prefs.getString(
                            GeofenceBroadcastReceiver.LAST_ALARM_TRIP_KEY,
                            null,
                        )
                        if (lastAlarmTrip != null && lastAlarmTrip != tripId) {
                            prefs.edit()
                                .remove(GeofenceBroadcastReceiver.LAST_ALARM_TRIP_KEY)
                                .apply()
                            NotificationManagerCompat.from(this)
                                .cancel(GeofenceBroadcastReceiver.ALARM_NOTIFICATION_ID)
                        }
                        result.success(null)
                    }
                    .addOnFailureListener { error ->
                        result.error("GEOFENCE_REGISTER_FAILED", error.localizedMessage, null)
                    }
            }
    }

    private fun createGeofence(id: String, latitude: Double, longitude: Double, radius: Float) =
        Geofence.Builder()
            .setRequestId(id)
            .setCircularRegion(latitude, longitude, radius)
            .setExpirationDuration(Geofence.NEVER_EXPIRE)
            .setTransitionTypes(Geofence.GEOFENCE_TRANSITION_ENTER or Geofence.GEOFENCE_TRANSITION_EXIT)
            .setNotificationResponsiveness(10_000)
            .build()

    private fun geofencePendingIntent(): android.app.PendingIntent {
        val intent = Intent(this, GeofenceBroadcastReceiver::class.java)
        var flags = android.app.PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            flags = flags or android.app.PendingIntent.FLAG_MUTABLE
        }
        return android.app.PendingIntent.getBroadcast(this, 7001, intent, flags)
    }

    private fun pendingTripId(
        prefs: android.content.SharedPreferences,
    ): String? {
        val raw = prefs.getString(GeofenceBroadcastReceiver.PENDING_EVENT_KEY, null)
            ?: return null
        return try {
            JSONObject(raw).optString("tripId").ifEmpty { null }
        } catch (_: Exception) {
            null
        }
    }

    private fun removeGeofences(result: MethodChannel.Result) {
        val prefs = getSharedPreferences(GeofenceBroadcastReceiver.PREFS_NAME, MODE_PRIVATE)
        prefs.edit()
            .remove(GeofenceBroadcastReceiver.ACTIVE_NAME_KEY)
            .remove(GeofenceBroadcastReceiver.ACTIVE_ID_KEY)
            .remove(GeofenceBroadcastReceiver.ACTIVE_SPEC_KEY)
            .remove(GeofenceBroadcastReceiver.PENDING_EVENT_KEY)
            .remove(GeofenceBroadcastReceiver.LAST_ALARM_TRIP_KEY)
            .apply()
        NotificationManagerCompat.from(this)
            .cancel(GeofenceBroadcastReceiver.APPROACH_NOTIFICATION_ID)
        NotificationManagerCompat.from(this)
            .cancel(GeofenceBroadcastReceiver.ALARM_NOTIFICATION_ID)
        LocationServices.getGeofencingClient(this)
            .removeGeofences(listOf(GeofenceBroadcastReceiver.ARRIVAL_ID, GeofenceBroadcastReceiver.APPROACH_ID))
            .addOnCompleteListener {
                result.success(null)
            }
    }

    private fun consumePendingEvent(result: MethodChannel.Result) {
        val prefs = getSharedPreferences(GeofenceBroadcastReceiver.PREFS_NAME, MODE_PRIVATE)
        val pending = prefs.getString(GeofenceBroadcastReceiver.PENDING_EVENT_KEY, null)
        prefs.edit().remove(GeofenceBroadcastReceiver.PENDING_EVENT_KEY).apply()
        if (pending == null) {
            result.success(null)
            return
        }
        val json = JSONObject(pending)
        result.success(
            mapOf(
                "type" to json.optString("type"),
                "name" to json.optString("name"),
                "tripId" to json.optString("tripId"),
                "timestamp" to json.optLong("timestamp"),
            ),
        )
    }

    /// Reports what is actually registered, for diagnostics. It deliberately
    /// does not claim more than the stored spec can prove: Play Services has no
    /// synchronous "is this geofence registered" query.
    private fun geofenceStatus(): Map<String, Any?> {
        val prefs = getSharedPreferences(
            GeofenceBroadcastReceiver.PREFS_NAME,
            MODE_PRIVATE,
        )
        val specRaw = prefs.getString(GeofenceBroadcastReceiver.ACTIVE_SPEC_KEY, null)
        val spec = try {
            specRaw?.let { JSONObject(it) }
        } catch (_: Exception) {
            null
        }
        val notificationManager = getSystemService(android.app.NotificationManager::class.java)
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        val background = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            checkSelfPermission(Manifest.permission.ACCESS_BACKGROUND_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        val arrivalRadius = spec?.optDouble("arrivalRadius", 0.0) ?: 0.0
        val approachRadius = spec?.optDouble("approachRadius", 0.0) ?: 0.0
        val lastEventAt = prefs.getLong(GeofenceBroadcastReceiver.LAST_EVENT_AT_KEY, 0L)
        return mapOf(
            "registered" to (spec != null),
            "tripId" to spec?.optString("tripId"),
            "destinationName" to spec?.optString("name"),
            "arrivalRadiusMeters" to arrivalRadius,
            "authorizationStatus" to when {
                fine && background -> "always"
                fine -> "whileInUse"
                else -> "denied"
            },
            "monitoredRegions" to when {
                spec == null -> 0
                approachRadius > arrivalRadius -> 2
                else -> 1
            },
            "fullScreenIntentAllowed" to hasAlarmPresentationAccess(),
            "notificationsEnabled" to
                NotificationManagerCompat.from(this).areNotificationsEnabled(),
            "exactAlarmsAllowed" to (
                Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                    getSystemService(android.app.AlarmManager::class.java)
                        .canScheduleExactAlarms()
                ),
            "lastEventAt" to lastEventAt.takeIf { it > 0 },
        )
    }

    private fun geofenceCapability(): Map<String, Any> {
        val notificationManager = getSystemService(android.app.NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                android.app.NotificationChannel(
                    GeofenceBroadcastReceiver.ALARM_CHANNEL,
                    "Destination alarm",
                    android.app.NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }
        return mapOf(
            "supported" to true,
            "fullScreenIntentSupported" to hasAlarmPresentationAccess(),
            // Play Services allows 100 geofences per app; WakePoint uses at
            // most two (arrival + approach) for one destination.
            "maxMonitoredRegions" to 100,
            "minimumRadiusMeters" to 100.0,
        )
    }

    private fun playTone(type: String, result: MethodChannel.Result) {
        val soundType = when (type) {
            "alarm" -> RingtoneManager.TYPE_ALARM
            else -> RingtoneManager.TYPE_RINGTONE
        }

        val uri: Uri = RingtoneManager.getDefaultUri(soundType)
        ringtone = RingtoneManager.getRingtone(applicationContext, uri)
        ringtone?.play()
        result.success(null)
    }

    private fun stopTone(result: MethodChannel.Result) {
        ringtone?.stop()
        result.success(null)
    }

    companion object {
        private const val ALARMCHANNEL = "com.leywin.wakepoint/alarm"
        private const val RINGTONECHANNEL = "com.leywin.wakepoint/tone"
        private const val GEOFENCE_CHANNEL = "com.leywin.wakepoint/geofencing"
        private const val DEEPLINK_CHANNEL = "com.leywin.wakepoint/deeplinks"
        private const val WIDGET_CHANNEL = "com.leywin.wakepoint/widget"
    }
}
