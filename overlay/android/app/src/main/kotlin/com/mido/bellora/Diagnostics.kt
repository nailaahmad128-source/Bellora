package com.mido.bellora

import android.app.ActivityManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import org.json.JSONObject

object Diagnostics {
    fun health(c: Context): Map<String, Any?> {
        val pm = c.getSystemService(Context.POWER_SERVICE) as PowerManager
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val am = c.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val notifPerm = Build.VERSION.SDK_INT < 33 ||
            c.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == android.content.pm.PackageManager.PERMISSION_GRANTED
        val notif = notifPerm && nm.areNotificationsEnabled()
        val fullScreen = Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()
        val filter = if (Build.VERSION.SDK_INT >= 23) nm.currentInterruptionFilter else 1
        val bgRestricted = if (Build.VERSION.SDK_INT >= 28)
            (c.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).isBackgroundRestricted else false
        val rules = BellStore.rules(c)
        var next: Map<String, Any?>? = null
        if (rules != null) {
            val e = PlanBuilder.build(rules, System.currentTimeMillis(), 120).firstOrNull()
            if (e != null) next = mapOf("at" to e.at, "title" to e.title, "registered" to BellScheduler.isRegistered(c, e.at))
        }
        val last = BellStore.lastEvent(c)
        return mapOf(
            "exact" to BellScheduler.canExact(c),
            "notif" to notif,
            "fullScreen" to fullScreen,
            "battery" to (Build.VERSION.SDK_INT < 23 || pm.isIgnoringBatteryOptimizations(c.packageName)),
            "bgRestricted" to bgRestricted,
            "dndBlocksAlarms" to (filter == NotificationManager.INTERRUPTION_FILTER_NONE),
            "alarmVol" to am.getStreamVolume(AudioManager.STREAM_ALARM),
            "alarmVolMax" to am.getStreamMaxVolume(AudioManager.STREAM_ALARM),
            "scheduled" to BellStore.getScheduled(c).size,
            "next" to next,
            "lastRenew" to BellStore.lastRenew(c),
            "lastReason" to BellStore.lastReason(c),
            "hasRules" to (rules != null),
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "sdk" to Build.VERSION.SDK_INT,
            "lastEvent" to (last?.let { mapOf("at" to it.optLong("at"), "state" to it.optString("state"), "delay" to it.optLong("delay")) }),
            "audio" to audio(c)
        )
    }

    private fun audio(c: Context): Map<String, Any?> {
        val out = HashMap<String, Any?>()
        val r = BellStore.rules(c)
        for (slot in listOf("start", "end", "brk", "warn")) {
            val configured = (r?.optJSONObject("sounds")?.optString(slot, "") ?: "").isNotEmpty()
            val path = BellStore.customSound(c, slot)
            var ms = 0
            if (path != null) {
                try {
                    val mr = MediaMetadataRetriever()
                    mr.setDataSource(path)
                    ms = (mr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION) ?: "0").toInt()
                    mr.release()
                } catch (e: Exception) { ms = 0 }
            }
            out[slot] = mapOf("custom" to configured, "ok" to (!configured || (path != null && ms > 0)), "ms" to ms)
        }
        return out
    }

    private fun tryStart(c: Context, i: Intent): Boolean = try {
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK); c.startActivity(i); true
    } catch (e: Exception) { false }

    fun openSetting(c: Context, type: String) {
        val uri = Uri.parse("package:" + c.packageName)
        val details = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, uri)
        when (type) {
            "exact" -> {
                val i = if (Build.VERSION.SDK_INT >= 31) Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, uri) else details
                if (!tryStart(c, i)) tryStart(c, details)
            }
            "notif" -> {
                val i = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, c.packageName)
                if (!tryStart(c, i)) tryStart(c, details)
            }
            "fullscreen" -> {
                val i = if (Build.VERSION.SDK_INT >= 34) Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, uri) else details
                if (!tryStart(c, i)) tryStart(c, details)
            }
            "battery" -> {
                if (!tryStart(c, Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))) tryStart(c, details)
            }
            "autostart" -> {
                val targets = listOf(
                    "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
                    "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
                    "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
                    "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
                    "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
                    "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
                    "com.transsion.phonemaster" to "com.cyin.himgr.autostart.AutoStartActivity"
                )
                var ok = false
                for ((pkg, cls) in targets) {
                    if (tryStart(c, Intent().setComponent(ComponentName(pkg, cls)))) { ok = true; break }
                }
                if (!ok) tryStart(c, details)
            }
            "sound" -> { if (!tryStart(c, Intent(Settings.ACTION_SOUND_SETTINGS))) tryStart(c, details) }
            else -> tryStart(c, details)
        }
    }
}
