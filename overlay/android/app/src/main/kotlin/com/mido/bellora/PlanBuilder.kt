package com.mido.bellora

import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

data class Ev(val at: Long, val type: String, val slot: String, val title: String, val body: String, val pr: Int)

/**
 * Native timetable resolver. Mirrors lib/engine.dart (periodsForDate).
 * Resolution order for a date:
 *  1. holiday range -> no bells
 *  2. one-day override (off / temporary timetable)
 *  3. active exam/ramadan profile whose date range contains the day (highest priority wins)
 *  4. otherwise every enabled regular/shift profile (their bells are merged)
 */
object PlanBuilder {
    fun build(r: JSONObject, fromMs: Long, days: Int): List<Ev> {
        if (!r.optBoolean("enabled", true)) return emptyList()
        val str = r.optJSONObject("str") ?: JSONObject()
        val inst = r.optString("inst", "")
        val warnMin = r.optInt("warnMin", 2)
        val out = ArrayList<Ev>()
        val base = Calendar.getInstance()
        base.timeInMillis = fromMs
        for (i in 0 until days) {
            val day = Calendar.getInstance()
            day.set(base.get(Calendar.YEAR), base.get(Calendar.MONTH), base.get(Calendar.DAY_OF_MONTH), 12, 0, 0)
            day.add(Calendar.DAY_OF_YEAR, i)
            val y = day.get(Calendar.YEAR)
            val mo = day.get(Calendar.MONTH)
            val d = day.get(Calendar.DAY_OF_MONTH)
            val wd = (day.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
            val date = String.format("%04d-%02d-%02d", y, mo + 1, d)
            for (p in periodsFor(r, date, wd)) {
                val s = p.optInt("s", -1)
                val e = p.optInt("e", -1)
                if (s < 0 || e <= s) continue
                val isBreak = p.optString("k") == "break"
                val name = p.optString("name")
                fun add(min: Int, type: String, slot: String, title: String, pr: Int) {
                    val c = Calendar.getInstance()
                    c.set(y, mo, d, min / 60, min % 60, 0)
                    c.set(Calendar.MILLISECOND, 0)
                    if (c.timeInMillis > fromMs) out.add(Ev(c.timeInMillis, type, slot, title, inst, pr))
                }
                add(s, "start", if (isBreak) "brk" else "start",
                    if (isBreak) str.optString("breakStarted") else name + " " + str.optString("started"), 2)
                add(e, "end", if (isBreak) "brk" else "end",
                    if (isBreak) str.optString("breakEnded") else name + " " + str.optString("ended"), 1)
                if (p.optBoolean("w", true) && !isBreak && e - s >= warnMin + 3) {
                    add(e - warnMin, "warn", "warn", name + ": " + str.optString("warnText"), 0)
                }
            }
        }
        // Coalesce simultaneous transitions into one physical ring, but retain every
        // logical event in the ledger/message (e.g. previous period ended + next began).
        val sorted = out.sortedWith(compareBy<Ev> { it.at }.thenByDescending { it.pr })
        val res = ArrayList<Ev>()
        var index = 0
        while (index < sorted.size) {
            val at = sorted[index].at
            val group = ArrayList<Ev>()
            while (index < sorted.size && sorted[index].at == at) group.add(sorted[index++])
            val winner = group.maxByOrNull { it.pr }!!
            val types = group.map { it.type }.distinct().joinToString("|")
            val titles = group.map { it.title }.filter { it.isNotBlank() }.distinct().joinToString(" / ")
            val bodies = group.map { it.body }.filter { it.isNotBlank() }.distinct().joinToString(" / ")
            res.add(winner.copy(type = types, title = titles, body = bodies))
        }
        return res
    }

    fun existsAt(r: JSONObject, at: Long, type: String): Boolean =
        build(r, at - 1, 2).any { ev ->
            ev.at == at && (ev.type.split('|').toSet().intersect(type.split('|').toSet()).isNotEmpty())
        }

    private fun inRange(date: String, from: String, to: String) = from.isNotEmpty() && to.isNotEmpty() && date >= from && date <= to

    private fun periodsFor(r: JSONObject, date: String, wd: Int): List<JSONObject> {
        val hol = r.optJSONArray("holidays") ?: JSONArray()
        for (i in 0 until hol.length()) {
            val h = hol.getJSONObject(i)
            if (inRange(date, h.optString("from"), h.optString("to"))) return emptyList()
        }
        val ov = r.optJSONArray("overrides") ?: JSONArray()
        for (i in 0 until ov.length()) {
            val o = ov.getJSONObject(i)
            if (o.optString("date") == date) {
                if (o.optBoolean("off", false)) return emptyList()
                val ps = o.optJSONArray("periods")
                if (ps != null) return toList(ps)
            }
        }
        val profiles = r.optJSONArray("profiles") ?: JSONArray()
        val ranged = ArrayList<JSONObject>()
        val regular = ArrayList<JSONObject>()
        for (i in 0 until profiles.length()) {
            val p = profiles.getJSONObject(i)
            if (!p.optBoolean("enabled", true)) continue
            val kind = p.optString("kind")
            if (kind == "ramadan" || kind == "exam") {
                if (inRange(date, p.optString("from"), p.optString("to"))) ranged.add(p)
            } else regular.add(p)
        }
        val chosen: List<JSONObject> =
            if (ranged.isNotEmpty()) listOf(ranged.maxByOrNull { it.optInt("priority", 0) }!!) else regular
        val out = ArrayList<JSONObject>()
        for (p in chosen) {
            val wds = p.optJSONArray("workDays") ?: continue
            var works = false
            for (k in 0 until wds.length()) if (wds.optInt(k) == wd) works = true
            if (!works) continue
            val ps = p.optJSONObject("days")?.optJSONArray(wd.toString()) ?: continue
            out.addAll(toList(ps))
        }
        return out
    }

    private fun toList(a: JSONArray): List<JSONObject> = (0 until a.length()).map { a.getJSONObject(it) }
}
