package com.mido.bellora

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class PlanBuilderTest {
    @Before
    fun utc() { TimeZone.setDefault(TimeZone.getTimeZone("UTC")) }

    // 2026-03-02 is a Monday.
    private fun ms(y: Int, m: Int, d: Int, h: Int = 0, mi: Int = 0): Long {
        val c = Calendar.getInstance()
        c.clear()
        c.set(y, m - 1, d, h, mi, 0)
        return c.timeInMillis
    }

    private fun period(name: String, s: Int, e: Int, kind: String = "period", warn: Boolean = true) =
        JSONObject().put("name", name).put("s", s).put("e", e).put("k", kind).put("w", warn)

    private fun profile(kind: String, ps: List<JSONObject>, from: String = "", to: String = "", priority: Int = 0, wds: List<Int> = listOf(1, 2, 3, 4, 5, 6)): JSONObject {
        val days = JSONObject()
        for (wd in 1..7) days.put(wd.toString(), JSONArray(ps))
        return JSONObject().put("id", "p_$kind$priority").put("kind", kind).put("enabled", true)
            .put("from", from).put("to", to).put("priority", priority)
            .put("workDays", JSONArray(wds)).put("days", days)
    }

    private fun rules(profiles: List<JSONObject>, holidays: List<JSONObject> = emptyList(), overrides: List<JSONObject> = emptyList()) =
        JSONObject().put("enabled", true).put("inst", "T").put("warnMin", 2)
            .put("str", JSONObject().put("started", "started").put("ended", "ended").put("breakStarted", "bs").put("breakEnded", "be").put("warnText", "warn"))
            .put("profiles", JSONArray(profiles)).put("holidays", JSONArray(holidays)).put("overrides", JSONArray(overrides))

    private val from = ms(2026, 3, 1, 23, 0)

    @Test
    fun oneNormalPeriodGivesStartWarnEnd() {
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520)))))
        val ev = PlanBuilder.build(r, from, 2)
        assertEquals(listOf("start", "warn", "end"), ev.map { it.type })
        assertEquals(ms(2026, 3, 2, 8, 0), ev[0].at)
        assertEquals(ms(2026, 3, 2, 8, 38), ev[1].at)
        assertEquals(ms(2026, 3, 2, 8, 40), ev[2].at)
    }

    @Test
    fun sundayIsNotAWorkingDay() {
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520)))))
        val ev = PlanBuilder.build(r, ms(2026, 2, 28, 0, 0), 1) // Saturday 28 Feb only; start at midnight
        assertEquals(3, ev.size)
        val sun = PlanBuilder.build(r, ms(2026, 3, 1, 0, 0), 1)  // Sunday
        assertTrue(sun.isEmpty())
    }

    @Test
    fun holidaySuppressesBells() {
        val h = JSONObject().put("from", "2026-03-02").put("to", "2026-03-02")
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520)))), holidays = listOf(h))
        assertTrue(PlanBuilder.build(r, from, 2).isEmpty())
    }

    @Test
    fun overrideOffSilencesTheDay() {
        val o = JSONObject().put("date", "2026-03-02").put("off", true)
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520)))), overrides = listOf(o))
        assertTrue(PlanBuilder.build(r, from, 2).isEmpty())
    }

    @Test
    fun overrideCustomPeriodsReplaceTheTimetable() {
        val o = JSONObject().put("date", "2026-03-02").put("off", false).put("periods", JSONArray(listOf(period("X", 600, 640))))
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520)))), overrides = listOf(o))
        val ev = PlanBuilder.build(r, from, 2)
        assertEquals(ms(2026, 3, 2, 10, 0), ev.first().at)
    }

    @Test
    fun examBeatsRamadanBeatsRegular() {
        val reg = profile("regular", listOf(period("R", 480, 520)))
        val ram = profile("ramadan", listOf(period("M", 540, 580)), "2026-03-01", "2026-03-30", 10)
        val exam = profile("exam", listOf(period("E", 600, 640)), "2026-03-02", "2026-03-02", 20)
        val r = rules(listOf(reg, ram, exam))
        assertEquals(ms(2026, 3, 2, 10, 0), PlanBuilder.build(r, from, 2).first().at)
        val next = PlanBuilder.build(r, ms(2026, 3, 2, 23, 0), 2) // Include Tuesday and Wednesday
        assertEquals(ms(2026, 3, 3, 9, 0), next.first().at)
    }

    @Test
    fun sameMinuteCoalescesTransitionWithoutLosingLogicalEvents() {
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520), period("P2", 520, 560)))))
        val ev = PlanBuilder.build(r, from, 2)
        assertEquals(5, ev.size)
        val transition = ev.first { it.at == ms(2026, 3, 2, 8, 40) }
        assertEquals(setOf("start", "end"), transition.type.split('|').toSet())
        assertTrue(transition.title.contains("P1"))
        assertTrue(transition.title.contains("P2"))
        assertTrue(PlanBuilder.existsAt(r, transition.at, transition.type))
    }

    @Test
    fun breakUsesBreakSlotAndNoWarning() {
        val r = rules(listOf(profile("regular", listOf(period("B", 600, 620, "break")))))
        val ev = PlanBuilder.build(r, from, 2)
        assertEquals(2, ev.size)
        assertTrue(ev.all { it.slot == "brk" })
    }

    @Test
    fun existsAtDetectsStaleAlarms() {
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520)))))
        assertTrue(PlanBuilder.existsAt(r, ms(2026, 3, 2, 8, 0), "start"))
        assertFalse(PlanBuilder.existsAt(r, ms(2026, 3, 2, 9, 0), "start"))
    }

    @Test
    fun disabledRulesProduceNothing() {
        val r = rules(listOf(profile("regular", listOf(period("P1", 480, 520))))).put("enabled", false)
        assertTrue(PlanBuilder.build(r, from, 2).isEmpty())
    }
}
