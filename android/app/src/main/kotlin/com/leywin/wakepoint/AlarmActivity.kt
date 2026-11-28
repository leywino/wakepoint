package com.leywin.wakepoint

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager

class AlarmActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Turn on the screen and allow the activity to be shown over the lock screen
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        )

        // Start the Flutter app when the alarm is triggered. This activity is a
        // trampoline only; the full-screen notification intent is the primary
        // path and this exists for the in-app tone/diagnostics flow.
        val source: Intent? = intent
        val next = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra(
                GeofenceBroadcastReceiver.EXTRA_EVENT_TYPE,
                source?.getStringExtra(GeofenceBroadcastReceiver.EXTRA_EVENT_TYPE),
            )
            putExtra(
                GeofenceBroadcastReceiver.EXTRA_LOCATION_NAME,
                source?.getStringExtra(GeofenceBroadcastReceiver.EXTRA_LOCATION_NAME),
            )
            putExtra(
                GeofenceBroadcastReceiver.EXTRA_TRIP_ID,
                source?.getStringExtra(GeofenceBroadcastReceiver.EXTRA_TRIP_ID),
            )
            putExtra(
                GeofenceBroadcastReceiver.EXTRA_EVENT_TIMESTAMP,
                source?.getLongExtra(
                    GeofenceBroadcastReceiver.EXTRA_EVENT_TIMESTAMP,
                    System.currentTimeMillis(),
                ) ?: System.currentTimeMillis(),
            )
        }
        startActivity(next)

        finish() // Close the native alarm activity after launching Flutter
    }
}
