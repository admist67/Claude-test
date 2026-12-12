package app.iskra.notify

import app.iskra.data.tr
import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import app.iskra.MainActivity
import app.iskra.R
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.Now
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

/** Habit reminders, the evening "streak in danger" nudge and the focus-timer alarm. */
object Notifier {
    const val CH_REMIND = "reminders"
    const val CH_TIMER = "timer"
    const val ACTION_REMIND = "app.iskra.REMIND"
    const val ACTION_EVENING = "app.iskra.EVENING"
    const val ACTION_TIMER = "app.iskra.TIMER"
    const val EXTRA_HABIT = "habit"

    private const val PREFS = "iskra_alarms"
    private const val KEY_IDS = "habit_ids"
    private const val RC_EVENING = 7001
    private const val RC_TIMER = 7002

    fun createChannels(ctx: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        nm.createNotificationChannel(
            NotificationChannel(CH_REMIND, tr("Нагадування", "Напоминания", "Reminders"), NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = tr("Нагадування про звички та стрік", "Напоминания о привычках и стрике", "Habit and streak reminders")
            },
        )
        nm.createNotificationChannel(
            NotificationChannel(CH_TIMER, tr("Таймер фокусу", "Таймер фокуса", "Focus timer"), NotificationManager.IMPORTANCE_HIGH).apply {
                description = tr("Сигнал про завершення фокус-сесії", "Сигнал об окончании фокус-сессии", "Alert when a focus session ends")
            },
        )
    }

    fun canNotify(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(ctx, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return false
        return NotificationManagerCompat.from(ctx).areNotificationsEnabled()
    }

    fun show(ctx: Context, id: Int, channel: String, title: String, text: String) {
        if (!canNotify(ctx)) return
        val open = PendingIntent.getActivity(
            ctx, 0,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val n = NotificationCompat.Builder(ctx, channel)
            .setSmallIcon(R.drawable.ic_stat_flame)
            .setColor(0xFFFF7A3D.toInt())
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setContentIntent(open)
            .setPriority(if (channel == CH_TIMER) NotificationCompat.PRIORITY_HIGH else NotificationCompat.PRIORITY_DEFAULT)
            .build()
        try {
            NotificationManagerCompat.from(ctx).notify(id, n)
        } catch (_: SecurityException) {
        }
    }

    private fun pending(ctx: Context, rc: Int, action: String, habitId: String? = null): PendingIntent {
        val i = Intent(ctx, AlarmReceiver::class.java).setAction(action)
        if (habitId != null) i.putExtra(EXTRA_HABIT, habitId)
        return PendingIntent.getBroadcast(ctx, rc, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    private fun epochMillis(day: Long, minute: Int): Long =
        LocalDate.ofEpochDay(day).atTime(LocalTime.of(minute / 60, minute % 60))
            .atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()

    private fun set(am: AlarmManager, at: Long, pi: PendingIntent, exact: Boolean) {
        try {
            if (exact && (Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms())) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            }
        } catch (_: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    /** Re-creates every alarm from the current state. Cheap enough to run after each save. */
    fun reschedule(ctx: Context, s: AppState) {
        val am = ctx.getSystemService(AlarmManager::class.java) ?: return
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val now = Now.current()
        val nowMs = System.currentTimeMillis()

        // habit reminders
        prefs.getStringSet(KEY_IDS, emptySet())?.forEach { am.cancel(pending(ctx, it.hashCode(), ACTION_REMIND, it)) }
        val ids = mutableSetOf<String>()
        if (s.onboarded && s.settings.habitReminders) {
            for (h in s.habits) {
                val m = h.reminderMinute ?: continue
                if (h.archived) continue
                var day = now.day
                var found = -1L
                for (i in 0..7) {
                    val d = day + i
                    if (!Engine.isScheduled(h.copy(createdDay = minOf(h.createdDay, d)), d)) continue
                    if (d == now.day && (m <= now.minute || Engine.isDone(s, d, h.id))) continue
                    found = d
                    break
                }
                if (found < 0) continue
                day = found
                set(am, epochMillis(day, m), pending(ctx, h.id.hashCode(), ACTION_REMIND, h.id), exact = false)
                ids += h.id
            }
        }
        prefs.edit().putStringSet(KEY_IDS, ids).apply()

        // evening streak guard
        val evening = pending(ctx, RC_EVENING, ACTION_EVENING)
        am.cancel(evening)
        if (s.onboarded && s.settings.eveningReminder) {
            val m = s.settings.eveningMinute
            val day = if (m > now.minute) now.day else now.day + 1
            set(am, epochMillis(day, m), evening, exact = false)
        }

        // focus timer end
        val timerPi = pending(ctx, RC_TIMER, ACTION_TIMER)
        am.cancel(timerPi)
        val t = s.timer
        if (t != null && t.running) {
            val left = Engine.timerRemainingMs(s, now.day, nowMs)
            if (left > 0) set(am, nowMs + left, timerPi, exact = true)
        }
    }
}
