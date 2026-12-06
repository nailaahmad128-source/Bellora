package com.mido.bellora

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.AlarmManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.Vibrator
import android.os.VibrationEffect

object BellNotify {
    const val CH = "bellora_bells"
    const val CH_FALLBACK = "bellora_fallback"

    fun channels(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val ch = NotificationChannel(CH, "Class Bell bells", NotificationManager.IMPORTANCE_HIGH)
        ch.setSound(null, null)
        ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        nm.createNotificationChannel(ch)
        val fb = NotificationChannel(CH_FALLBACK, "Class Bell bells (backup)", NotificationManager.IMPORTANCE_HIGH)
        val rid = c.resources.getIdentifier("bell_start", "raw", c.packageName)
        if (rid != 0) {
            fb.setSound(Uri.parse("android.resource://" + c.packageName + "/" + rid),
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
        }
        fb.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        nm.createNotificationChannel(fb)
    }

    fun build(c: Context, channel: String, title: String, body: String, slot: String): Notification {
        val stop = Intent(c, BellStopReceiver::class.java).setAction(BellStopReceiver.ACTION_STOP)
            .putExtra("repeatMin", BellStore.setting(c, "repeatMin", 0))
            .putExtra("slot", slot).putExtra("title", title).putExtra("body", body)
        val stopPi = PendingIntent.getBroadcast(c, 5101, stop,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, channel) else Notification.Builder(c)
        b.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title).setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(stopPi)
            .addAction(android.R.drawable.ic_media_pause,
                if (BellStore.rules(c)?.optString("languageCode") == "ur") "خاموش کریں" else "Stop",
                stopPi)
            .setAutoCancel(false)
        return b.build()
    }
}

class BellService : Service() {
    private var mp: MediaPlayer? = null
    private var wl: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())
    private var prevAlarmVol = -1
    private var at = 0L
    private var type = ""
    private var vibrator: Vibrator? = null

    companion object {
        private const val NID = 4101

        fun start(c: Context, slot: String, title: String, body: String, at: Long = 0L, type: String = "") {
            val i = Intent(c, BellService::class.java).putExtra("slot", slot).putExtra("title", title)
                .putExtra("body", body).putExtra("at", at).putExtra("type", type)
            try {
                // A fresh scheduled bell takes priority over a pending one-time repeat.
                // This prevents an old repeat from unexpectedly overlapping the next timetable bell.
                BellStopReceiver.cancelPendingRepeat(c)
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (e: Exception) {
                // Foreground-service start was refused (OEM / Android restriction). Fall back to an
                // alarm-sound notification. We record 'fallback' (not 'play') because we cannot confirm audio.
                try {
                    BellNotify.channels(c)
                    val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.notify(NID + 1, BellNotify.build(c, BellNotify.CH_FALLBACK, title, body, slot))
                    BellStore.mark(c, at, type, "fallback")
                } catch (e2: Exception) {
                    BellStore.mark(c, at, type, "fail")
                }
            }
        }
    }

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, flags: Int, startId: Int): Int {
        val slot = i?.getStringExtra("slot") ?: "start"
        val title = i?.getStringExtra("title") ?: "Class Bell"
        val body = i?.getStringExtra("body") ?: ""
        at = i?.getLongExtra("at", 0L) ?: 0L
        type = i?.getStringExtra("type") ?: ""
        BellNotify.channels(this)
        val n = BellNotify.build(this, BellNotify.CH, title, body, slot)
        try {
            if (Build.VERSION.SDK_INT >= 29) startForeground(NID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            else startForeground(NID, n)
        } catch (e: Exception) {
            // If Android refuses foreground playback, make a best-effort audible notification
            // fallback. This is recorded separately and never counted as confirmed playback.
            try {
                val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.notify(NID + 1, BellNotify.build(this, BellNotify.CH_FALLBACK, title, body, slot))
                BellStore.mark(this, at, type, "fallback")
            } catch (_: Exception) {
                BellStore.mark(this, at, type, "fail")
            }
            stopSelf()
            return START_NOT_STICKY
        }
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "bellora:bell").apply { acquire(90_000) }
        if (BellStore.settingBool(this, "vibration", true)) startVibration()
        play(slot)
        return START_NOT_STICKY
    }

    private fun newPlayer(): MediaPlayer {
        val m = MediaPlayer()
        m.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
        return m
    }

    private fun defaultRaw(slot: String): String = when (slot) {
        "start" -> "bell_start"
        "warn" -> "bell_warn"
        "brk" -> "bell_brk"
        else -> "bell_end"
    }

    private fun play(slot: String) {
        var m: MediaPlayer? = null
        try {
            val custom = BellStore.customSound(this, slot)
            if (custom != null) {
                try {
                    m = newPlayer(); m.setDataSource(custom); m.prepare()
                } catch (e: Exception) { m?.release(); m = null }
            }
            if (m == null) {
                val rid = resources.getIdentifier(defaultRaw(slot), "raw", packageName)
                if (rid == 0) throw IllegalStateException("default sound missing")
                m = newPlayer()
                val afd = resources.openRawResourceFd(rid)
                m.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                m.prepare()
            }
            val vol = BellStore.setting(this, "volume", 100).coerceIn(0, 100) / 100f
            m.setVolume(vol, vol)
            if (BellStore.settingBool(this, "boost", true)) boostAlarmVolume()
            m.setOnCompletionListener { done() }
            m.setOnErrorListener { _, _, _ -> BellStore.mark(this, at, type, "fail"); done(); true }
            m.start()
            mp = m
            BellStore.mark(this, at, type, "play") // playback engine started; audibility cannot be verified
            val maxSec = BellStore.setting(this, "maxSec", 0)
            if (maxSec > 0) handler.postDelayed({ done() }, maxSec * 1000L)
        } catch (e: Exception) {
            m?.release()
            BellStore.mark(this, at, type, "fail")
            done()
        }
    }

    private fun startVibration() {
        try {
            vibrator = if (Build.VERSION.SDK_INT >= 31) {
                getSystemService(Vibrator::class.java)
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            val pattern = longArrayOf(0, 700, 350, 700, 350)
            if (Build.VERSION.SDK_INT >= 26) {
                vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
        } catch (_: Exception) { }
    }

    private fun stopVibration() {
        try { vibrator?.cancel() } catch (_: Exception) { }
        vibrator = null
    }

    private fun boostAlarmVolume() {
        try {
            val a = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            prevAlarmVol = a.getStreamVolume(AudioManager.STREAM_ALARM)
            a.setStreamVolume(AudioManager.STREAM_ALARM, a.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0)
        } catch (e: Exception) { prevAlarmVol = -1 }
    }

    private fun restoreAlarmVolume() {
        if (prevAlarmVol >= 0) {
            try {
                (getSystemService(Context.AUDIO_SERVICE) as AudioManager).setStreamVolume(AudioManager.STREAM_ALARM, prevAlarmVol, 0)
            } catch (e: Exception) { }
            prevAlarmVol = -1
        }
    }

    private fun done() {
        handler.removeCallbacksAndMessages(null)
        try { mp?.stop() } catch (e: Exception) { }
        mp?.release(); mp = null
        restoreAlarmVolume()
        stopVibration()
        if (Build.VERSION.SDK_INT >= 24) stopForeground(Service.STOP_FOREGROUND_REMOVE) else stopForeground(true)
        // Remove the persistent foreground notification when playback is complete.
        try { (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NID) } catch (_: Exception) { }
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        mp?.release(); mp = null
        restoreAlarmVolume()
        stopVibration()
        wl?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }
}
