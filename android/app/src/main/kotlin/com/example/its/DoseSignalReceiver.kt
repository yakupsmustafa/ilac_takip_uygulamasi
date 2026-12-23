package com.example.its

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

class DoseSignalReceiver : BroadcastReceiver() {
    companion object {
        private const val TIMES = "times"
        private fun prefs(context: Context) =
            context.getSharedPreferences("DoseSignal", Context.MODE_PRIVATE)

        private fun intent(context: Context, time: Long): PendingIntent {
            val intent = Intent(context, DoseSignalReceiver::class.java)
                .setAction("dose.$time").putExtra("at", time)
            return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        }

        fun sync(context: Context, times: Set<Long>) {
            val alarms = context.getSystemService(AlarmManager::class.java)
            val previous = prefs(context).getStringSet(TIMES, emptySet()).orEmpty()
            val now = System.currentTimeMillis()
            val next = times.filter { it > now }.toSet()
            for (value in previous) {
                val at = value.toLong()
                if (at !in next) alarms.cancel(intent(context, at))
            }
            prefs(context).edit().putStringSet(TIMES, next.map { it.toString() }.toSet()).apply()
            if (Build.VERSION.SDK_INT >= 31 && !alarms.canScheduleExactAlarms()) {
                Log.w("DosePlan", "Exact alarm permission missing")
                return
            }
            val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE)
            for (time in next) {
                alarms.setAlarmClock(AlarmManager.AlarmClockInfo(time, open), intent(context, time))
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val time = intent.getLongExtra("at", 0L)
        if (System.currentTimeMillis() - time !in 0L..60000L) return
        val scheduled = prefs(context).getStringSet(TIMES, emptySet()).orEmpty()
        if (time.toString() !in scheduled) return
        prefs(context).edit().putStringSet(TIMES, scheduled - time.toString()).apply()
        context.startForegroundService(Intent(context, RingService::class.java).putExtra("at", time))
    }
}
