package com.mido.bellora

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.Calendar

/**
 * All engine state lives in device-protected storage so bells can be re-armed
 * after a reboot even before the user unlocks the phone (Direct Boot).
 */
object BellStore {
    const val GRACE_MS = 120_000L

    fun ctx(c: Context): Context =
        if (Build.VERSION.SDK_INT >= 24) c.createDeviceProtectedStorageContext() else c

    private fun p(c: Context): SharedPreferences =
        ctx(c).getSharedPreferences("bellora_engine_v2", Context.MODE_PRIVATE)

    // ---- rules (timetable definition pushed from Flutter) ----
    fun saveRules(c: Context, json: String) { p(c).edit().putString("rules", json).apply() }

    fun rules(c: Context): JSONObject? {
        val s = p(c).getString("rules", null) ?: return null
        return try { JSONObject(s) } catch (e: Exception) { null }
    }

    fun soundsDir(c: Context): File {
        val d = File(ctx(c).filesDir, "sounds")
        if (!d.exists()) d.mkdirs()
        return d
    }

    /** Returns the custom sound path for a slot only if the file really exists. */
    fun customSound(c: Context, slot: String): String? {
        val r = rules(c) ?: return null
        val path = r.optJSONObject("sounds")?.optString(slot, "") ?: ""
        if (path.isEmpty()) return null
        val f = File(path)
        return if (f.exists() && f.length() > 0) path else null
    }

    fun setting(c: Context, key: String, def: Int): Int = rules(c)?.optInt(key, def) ?: def
    fun settingBool(c: Context, key: String, def: Boolean): Boolean = rules(c)?.optBoolean(key, def) ?: def

    // ---- scheduled bookkeeping ----
    fun getScheduled(c: Context): List<Int> {
        val s = p(c).getString("scheduled", "") ?: ""
        return if (s.isEmpty()) emptyList() else s.split(",").mapNotNull { it.toIntOrNull() }
    }

    fun setScheduled(c: Context, ids: List<Int>) {
        p(c).edit().putString("scheduled", ids.joinToString(",")).apply()
    }

    fun lastRenew(c: Context): Long = p(c).getLong("lastRenew", 0L)
    fun setLastRenew(c: Context, t: Long, reason: String) {
        p(c).edit().putLong("lastRenew", t).putString("lastReason", reason).apply()
    }
    fun lastReason(c: Context): String = p(c).getString("lastReason", "") ?: ""

    // ---- ledger: honest record of what was scheduled and what we could observe ----
    // key = scheduled epoch ms, value = {t: type, s: state, d: delaySec, u: updatedMs}
    // states: sched, recv (receiver ran), play (MediaPlayer.start succeeded), fail (playback error),
    //         late (arrived too late, skipped), fallback (notification only), missed (never observed)
    @Synchronized
    fun ledger(c: Context): JSONObject {
        return try { JSONObject(p(c).getString("ledger", "{}") ?: "{}") } catch (e: Exception) { JSONObject() }
    }

    @Synchronized
    private fun saveLedger(c: Context, l: JSONObject) { p(c).edit().putString("ledger", l.toString()).apply() }

    @Synchronized
    fun state(c: Context, at: Long): String = ledger(c).optJSONObject(at.toString())?.optString("s", "") ?: ""

    @Synchronized
    fun mark(c: Context, at: Long, type: String, state: String, delaySec: Long = -1) {
        if (at <= 0) return
        val l = ledger(c)
        val e = l.optJSONObject(at.toString()) ?: JSONObject().put("t", type)
        e.put("s", state)
        if (delaySec >= 0) e.put("d", delaySec)
        e.put("u", System.currentTimeMillis())
        l.put(at.toString(), e)
        saveLedger(c, l)
    }

    /** Past 'sched' entries that never produced any observation become 'missed'. Old entries are trimmed. */
    @Synchronized
    fun reconcile(c: Context, now: Long) {
        val l = ledger(c)
        val drop = ArrayList<String>()
        val it = l.keys()
        while (it.hasNext()) {
            val k = it.next()
            val at = k.toLongOrNull() ?: continue
            val e = l.optJSONObject(k) ?: continue
            if (at < now - 15L * 86400000L) { drop.add(k); continue }
            if (e.optString("s") == "sched" && at < now - GRACE_MS) e.put("s", "missed")
        }
        drop.forEach { l.remove(it) }
        saveLedger(c, l)
    }

    /** Replaces all future 'sched' entries with the freshly registered set. */
    @Synchronized
    fun registerFuture(c: Context, evs: List<Ev>, now: Long) {
        val l = ledger(c)
        val drop = ArrayList<String>()
        val it = l.keys()
        while (it.hasNext()) {
            val k = it.next()
            val at = k.toLongOrNull() ?: continue
            if (at >= now - GRACE_MS && l.optJSONObject(k)?.optString("s") == "sched") drop.add(k)
        }
        drop.forEach { l.remove(it) }
        for (e in evs) {
            if (l.has(e.at.toString())) continue
            l.put(e.at.toString(), JSONObject().put("t", e.type).put("s", "sched").put("u", now))
        }
        saveLedger(c, l)
    }

    fun score(c: Context, days: Int): JSONObject {
        val now = System.currentTimeMillis()
        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0); cal.set(Calendar.MINUTE, 0); cal.set(Calendar.SECOND, 0); cal.set(Calendar.MILLISECOND, 0)
        cal.add(Calendar.DAY_OF_YEAR, -(days - 1))
        val from = cal.timeInMillis
        val l = ledger(c)
        var total = 0; var onTime = 0; var delayed = 0; var played = 0; var failed = 0
        var skipped = 0; var missed = 0; var awaiting = 0; var receivedUnconfirmed = 0; var notifOnly = 0; var upcoming = 0
        val dayTotal = IntArray(days); val dayOk = IntArray(days)
        val it = l.keys()
        while (it.hasNext()) {
            val k = it.next()
            val at = k.toLongOrNull() ?: continue
            if (at < from) continue
            val e = l.optJSONObject(k) ?: continue
            val s = e.optString("s")
            if (at > now) { upcoming++; continue }
            val idx = ((at - from) / 86400000L).toInt().coerceIn(0, days - 1)
            if (s == "sched") { awaiting++; continue }
            total++; dayTotal[idx]++
            val d = e.optLong("d", 0)
            when (s) {
                "play" -> { played++; if (d <= 30) { onTime++; dayOk[idx]++ } else delayed++ }
                // Receiver delivery is not proof that audio playback started.
                "recv" -> { receivedUnconfirmed++; if (d > 30) delayed++ }
                "fallback" -> { notifOnly++; if (d > 30) delayed++ }
                "fail" -> failed++
                "late" -> skipped++
                "missed" -> missed++
            }
        }
        val arr = JSONArray()
        for (i in 0 until days) {
            val dc = Calendar.getInstance(); dc.timeInMillis = from; dc.add(Calendar.DAY_OF_YEAR, i)
            arr.put(JSONObject().put("date", String.format("%04d-%02d-%02d", dc.get(Calendar.YEAR), dc.get(Calendar.MONTH) + 1, dc.get(Calendar.DAY_OF_MONTH))).put("total", dayTotal[i]).put("ok", dayOk[i]))
        }
        return JSONObject().put("total", total).put("onTime", onTime).put("delayed", delayed).put("played", played)
            .put("failed", failed).put("skipped", skipped).put("missed", missed).put("awaiting", awaiting)
            .put("receivedUnconfirmed", receivedUnconfirmed).put("notifOnly", notifOnly).put("upcoming", upcoming).put("daily", arr)
    }

    fun lastEvent(c: Context): JSONObject? {
        val l = ledger(c)
        var best = 0L
        val it = l.keys()
        while (it.hasNext()) {
            val k = it.next()
            val at = k.toLongOrNull() ?: continue
            val s = l.optJSONObject(k)?.optString("s") ?: continue
            if ((s == "play" || s == "recv" || s == "fail" || s == "fallback") && at > best) best = at
        }
        if (best == 0L) return null
        val e = l.optJSONObject(best.toString()) ?: return null
        return JSONObject().put("at", best).put("state", e.optString("s")).put("delay", e.optLong("d", 0))
    }
}
