package com.mido.bellora

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/**
 * Rolling-window scheduler that renews itself:
 *  - after every bell that fires,
 *  - at boot / unlock, time change, timezone change, app update, exact-alarm permission change,
 *  - and by a daily renewal alarm (03:00) so even long holidays never run the schedule dry.
 * The Flutter app is NOT needed for renewal; it only pushes timetable changes.
 */
object BellScheduler {
    private const val MAX_ALARMS = 200
    private const val WINDOW_DAYS = 14
    const val RENEW_CODE = 1

    private fun am(c: Context) = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    fun canExact(c: Context): Boolean = Build.VERSION.SDK_INT < 31 || am(c).canScheduleExactAlarms()

    private fun bellIntent(c: Context) = Intent(c, BellReceiver::class.java)

    /** True only if Bellora scheduled this bell AND Android still holds its PendingIntent. */
    fun isRegistered(c: Context, at: Long): Boolean {
        val code = (at / 60000L).toInt()
        if (!BellStore.getScheduled(c).contains(code)) return false
        return PendingIntent.getBroadcast(c, code, bellIntent(c), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE) != null
    }

    private fun cancelBells(c: Context) {
        val a = am(c)
        for (id in BellStore.getScheduled(c)) {
            PendingIntent.getBroadcast(c, id, bellIntent(c), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)?.let {
                a.cancel(it); it.cancel()
            }
        }
        BellStore.setScheduled(c, emptyList())
    }

    fun cancelAll(c: Context) {
        cancelBells(c)
        PendingIntent.getBroadcast(c, RENEW_CODE, Intent(c, RenewReceiver::class.java), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)?.let {
            am(c).cancel(it); it.cancel()
        }
    }

    @Synchronized
    fun schedule(c: Context, reason: String) {
        val now = System.currentTimeMillis()
        BellStore.reconcile(c, now)
        cancelBells(c)
        val rules = BellStore.rules(c)
        if (rules == null || !rules.optBoolean("enabled", true)) {
            // Disabled means no future work at all, including the self-renewal alarm.
            cancelAll(c)
            BellStore.registerFuture(c, emptyList(), now)
            BellStore.setLastRenew(c, now, reason)
            return
        }
        val events = PlanBuilder.build(rules, now, WINDOW_DAYS).take(MAX_ALARMS)
        val a = am(c)
        val exact = canExact(c)
        val show = PendingIntent.getActivity(c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val ids = ArrayList<Int>()
        val registered = ArrayList<Ev>()
        for (e in events) {
            val code = (e.at / 60000L).toInt()
            val i = bellIntent(c).putExtra("at", e.at).putExtra("type", e.type).putExtra("slot", e.slot)
                .putExtra("title", e.title).putExtra("body", e.body)
            val pi = PendingIntent.getBroadcast(c, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            try {
                if (exact) a.setAlarmClock(AlarmManager.AlarmClockInfo(e.at, show), pi)
                else a.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, e.at, pi)
                ids.add(code)
                registered.add(e)
            } catch (t: SecurityException) { /* permission revoked: health screen reports it */ }
        }
        BellStore.setScheduled(c, ids)
        BellStore.registerFuture(c, registered, now)
        scheduleRenewal(c, now, exact)
        BellStore.setLastRenew(c, now, reason)
    }

    private fun scheduleRenewal(c: Context, now: Long, exact: Boolean) {
        val cal = Calendar.getInstance()
        cal.timeInMillis = now
        cal.set(Calendar.HOUR_OF_DAY, 3); cal.set(Calendar.MINUTE, 0); cal.set(Calendar.SECOND, 0); cal.set(Calendar.MILLISECOND, 0)
        if (cal.timeInMillis <= now + 60_000L) cal.add(Calendar.DAY_OF_YEAR, 1)
        val pi = PendingIntent.getBroadcast(c, RENEW_CODE, Intent(c, RenewReceiver::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        try {
            if (exact) am(c).setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
            else am(c).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
        } catch (t: SecurityException) { }
    }
}
