package com.mido.bellora

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

class BelloraWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        updateAll(context)
        scheduleRefresh(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) updateAll(context)
    }

    companion object {
        private const val ACTION_REFRESH = "com.mido.bellora.WIDGET_REFRESH"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, BelloraWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            ids.forEach { id ->
                val views = RemoteViews(context.packageName, R.layout.bellora_widget)
                val now = Calendar.getInstance()
                val hh = now.get(Calendar.HOUR_OF_DAY).toString().padStart(2, '0')
                val mm = now.get(Calendar.MINUTE).toString().padStart(2, '0')
                views.setTextViewText(R.id.widget_clock, "$hh:$mm")

                val next = nextPeriod(BellStore.rules(context), now)
                if (next == null) {
                    val lang = BellStore.rules(context)?.optString("languageCode", "en") ?: "en"
                    views.setTextViewText(R.id.widget_period, when (lang) {
                        "ur" -> "آج کوئی اگلا پیریڈ نہیں"
                        "ar" -> "لا توجد حصة تالية اليوم"
                        "es" -> "No hay más períodos hoy"
                        "fr" -> "Aucune période restante aujourd’hui"
                        "de" -> "Heute keine weitere Stunde"
                        else -> "No upcoming period today"
                    })
                    views.setTextViewText(R.id.widget_remaining, when (lang) {
                        "ur" -> "اگلی گھنٹی دستیاب نہیں"
                        "ar" -> "لا يوجد جرس قادم"
                        "es" -> "No hay próxima campana"
                        "fr" -> "Pas de prochaine sonnerie"
                        "de" -> "Keine nächste Klingel"
                        else -> "No next bell available"
                    })
                } else {
                    views.setTextViewText(R.id.widget_period, next.first)
                    val seconds = ((next.second - System.currentTimeMillis()).coerceAtLeast(0L) / 1000L)
                    val h = seconds / 3600
                    val m = (seconds % 3600) / 60
                    val s = seconds % 60
                    val remain = if (h > 0) String.format("%02d:%02d:%02d", h, m, s)
                                 else String.format("%02d:%02d", m, s)
                    val lang = BellStore.rules(context)?.optString("languageCode", "en") ?: "en"
                    val prefix = when (lang) {
                        "ur" -> "اگلی گھنٹی تک"
                        "ar" -> "الوقت حتى الجرس"
                        "es" -> "Tiempo hasta el timbre"
                        "fr" -> "Temps avant la sonnerie"
                        "de" -> "Zeit bis zum Klingeln"
                        "tr" -> "Zile kalan süre"
                        "id" -> "Waktu hingga bel"
                        "hi" -> "अगली घंटी तक"
                        "bn" -> "পরবর্তী ঘণ্টা পর্যন্ত"
                        "zh" -> "距离下次铃声"
                        "ru" -> "До следующего звонка"
                        "fa" -> "زمان تا زنگ بعدی"
                        "sw" -> "Muda hadi kengele"
                        else -> "Time until next bell"
                    }
                    views.setTextViewText(R.id.widget_remaining, "$prefix $remain")
                }
                val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
                if (launch != null) {
                    val pi = PendingIntent.getActivity(context, 4100, launch,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                    views.setOnClickPendingIntent(R.id.widget_root, pi)
                }
                manager.updateAppWidget(id, views)
            }
        }

        private fun nextPeriod(rules: JSONObject?, now: Calendar): Pair<String, Long>? {
            if (rules == null || !rules.optBoolean("enabled", true)) return null
            val profiles = rules.optJSONArray("profiles") ?: return null
            val isoDay = (now.get(Calendar.DAY_OF_WEEK) + 5) % 7 + 1
            val currentMinute = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
            val today = Calendar.getInstance().apply {
                set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            }
            var bestAt = Long.MAX_VALUE
            var bestName: String? = null
            for (i in 0 until profiles.length()) {
                val profile = profiles.optJSONObject(i) ?: continue
                if (!profile.optBoolean("enabled", true)) continue
                val days = profile.optJSONArray("workDays") ?: continue
                var worksToday = false
                for (j in 0 until days.length()) if (days.optInt(j) == isoDay) worksToday = true
                if (!worksToday) continue
                val dayMap = profile.optJSONObject("days") ?: continue
                val periods = dayMap.optJSONArray(isoDay.toString()) ?: continue
                for (j in 0 until periods.length()) {
                    val p = periods.optJSONObject(j) ?: continue
                    val start = p.optInt("s", -1)
                    if (start <= currentMinute) continue
                    val at = today.timeInMillis + (start - currentMinute) * 60_000L
                    if (at < bestAt) {
                        bestAt = at
                        bestName = p.optString("name", "اگلا پیریڈ")
                    }
                }
            }
            return if (bestName == null) null else Pair(bestName!!, bestAt)
        }

        private fun scheduleRefresh(context: Context) {
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, BelloraWidgetProvider::class.java).setAction(ACTION_REFRESH)
            val pi = PendingIntent.getBroadcast(context, 4101, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            alarm.setInexactRepeating(AlarmManager.ELAPSED_REALTIME, SystemClock.elapsedRealtime() + 60_000L,
                60_000L, pi)
        }
    }
}
