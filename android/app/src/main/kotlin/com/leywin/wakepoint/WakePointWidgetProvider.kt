package com.leywin.wakepoint

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Home-screen widget that mirrors the persisted trip state written by the
 * Flutter widget channel. The widget never talks to the geofencing code
 * directly; it only renders the last state Flutter handed over.
 */
class WakePointWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(widgetId, buildViews(context))
        }
    }

    private fun buildViews(context: Context): RemoteViews {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isTracking = prefs.getBoolean(KEY_TRACKING, false)
        val destination = prefs.getString(KEY_DESTINATION, null)
        val distance = prefs.getString(KEY_DISTANCE, null)?.toDoubleOrNull()
        val isApproaching = prefs.getBoolean(KEY_APPROACHING, false)
        val updatedAt = prefs.getLong(KEY_UPDATED_AT, 0L)

        val views = RemoteViews(context.packageName, R.layout.wakepoint_widget)
        views.setTextViewText(
            R.id.widget_title,
            if (isTracking && !destination.isNullOrBlank()) {
                destination
            } else {
                "WakePoint"
            },
        )
        views.setTextViewText(
            R.id.widget_status,
            when {
                !isTracking -> "No active trip"
                distance != null -> "Monitoring · ${formatDistance(distance)} away"
                isApproaching -> "Approaching destination"
                else -> "Monitoring destination"
            },
        )
        views.setTextViewText(
            R.id.widget_footer,
            when {
                !isTracking -> "Open WakePoint to start a trip"
                updatedAt <= 0L -> "Waiting for a location update"
                else -> "Updated ${formatAge(System.currentTimeMillis() - updatedAt)}"
            },
        )

        val openApp = PendingIntent.getActivity(
            context,
            8100,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_root, openApp)
        return views
    }

    private fun formatDistance(meters: Double): String {
        if (!meters.isFinite() || meters < 0) return "unknown distance"
        return if (meters >= 1000) {
            String.format("%.1f km", meters / 1000)
        } else {
            "${meters.toInt()} m"
        }
    }

    private fun formatAge(millis: Long): String {
        val minutes = (millis / 60_000).coerceAtLeast(0)
        return when {
            minutes < 1 -> "just now"
            minutes == 1L -> "1 min ago"
            minutes < 60 -> "$minutes min ago"
            else -> "${minutes / 60} h ago"
        }
    }

    companion object {
        const val PREFS_NAME = "wakepoint_widget"
        const val KEY_TRACKING = "is_tracking"
        const val KEY_DESTINATION = "destination_name"
        const val KEY_TRIP_ID = "trip_id"
        const val KEY_DISTANCE = "distance_meters"
        const val KEY_APPROACHING = "is_approaching"
        const val KEY_UPDATED_AT = "updated_at"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, WakePointWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            val provider = WakePointWidgetProvider()
            ids.forEach { id ->
                manager.updateAppWidget(id, provider.buildViews(context))
            }
        }
    }
}
