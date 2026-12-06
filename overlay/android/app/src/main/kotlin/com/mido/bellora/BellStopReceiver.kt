package com.mido.bellora

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class BellStopReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_STOP = "com.mido.bellora.STOP_BELL"
        private const val REPEAT_REQUEST_CODE = 5102

        fun cancelPendingRepeat(context: Context) {
            val intent = Intent(context, BellRepeatReceiver::class.java)
            val pending = PendingIntent.getBroadcast(
                context,
                REPEAT_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            ) ?: return
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarm.cancel(pending)
            pending.cancel()
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        context.stopService(Intent(context, BellService::class.java))
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
        nm.cancel(4101)
        nm.cancel(4102)
        val minutes = intent.getIntExtra("repeatMin", 0).coerceIn(0, 2)
        if (minutes <= 0) return

        val repeat = Intent(context, BellRepeatReceiver::class.java)
            .putExtra("slot", intent.getStringExtra("slot") ?: "start")
            .putExtra("title", intent.getStringExtra("title") ?: "Class Bell")
            .putExtra("body", intent.getStringExtra("body") ?: "")
        val pi = PendingIntent.getBroadcast(context, REPEAT_REQUEST_CODE, repeat,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val at = System.currentTimeMillis() + minutes * 60_000L
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            // Use an exact repeat when Android grants the app exact-alarm access;
            // otherwise keep a battery-friendly inexact fallback.
            if (Build.VERSION.SDK_INT >= 23 && BellScheduler.canExact(context)) {
                alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            } else if (Build.VERSION.SDK_INT >= 23) {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            } else {
                alarm.set(AlarmManager.RTC_WAKEUP, at, pi)
            }
        } catch (_: SecurityException) {
            try { alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi) } catch (_: Exception) { }
        }
    }
}

class BellRepeatReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Do not ring a delayed repeat after the user has disabled Bellora.
        val rules = BellStore.rules(context)
        if (rules == null || !rules.optBoolean("enabled", true)) return
        BellService.start(
            context,
            intent.getStringExtra("slot") ?: "start",
            intent.getStringExtra("title") ?: "Class Bell",
            intent.getStringExtra("body") ?: ""
        )
    }
}
