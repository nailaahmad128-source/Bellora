package com.mido.bellora

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BellReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val at = i.getLongExtra("at", 0L)
        val type = i.getStringExtra("type") ?: ""
        val slot = i.getStringExtra("slot") ?: "start"
        val title = i.getStringExtra("title") ?: "Class Bell"
        val body = i.getStringExtra("body") ?: ""
        val now = System.currentTimeMillis()
        try {
            val prev = BellStore.state(c, at)
            val dup = prev == "recv" || prev == "play" || prev == "fail" || prev == "late" || prev == "fallback"
            val rules = BellStore.rules(c)
            // Ignore stale alarms (timetable changed) and duplicates.
            if (!dup && rules != null && PlanBuilder.existsAt(rules, at, type)) {
                val delay = (now - at) / 1000L
                if (now - at > 90_000L) {
                    BellStore.mark(c, at, type, "late", delay)
                } else {
                    BellStore.mark(c, at, type, "recv", delay)
                    BellService.start(c, slot, title, body, at, type)
                }
            }
        } finally {
            BellScheduler.schedule(c, "bell")
        }
    }
}
