package app.iskra.notify

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import app.iskra.data.Engine
import app.iskra.data.Now
import app.iskra.data.Store
import app.iskra.data.plural

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Store.init(context)
        val today = Now.current().day
        when (intent.action) {
            Notifier.ACTION_REMIND -> {
                val id = intent.getStringExtra(Notifier.EXTRA_HABIT) ?: return
                val s = Store.act().s
                val h = Engine.habit(s, id)
                if (h != null && Engine.isScheduled(h, today) && !Engine.isDone(s, today, id)) {
                    val streak = Engine.habitStreak(s, h, today)
                    val tail = if (streak > 0) " Серия: $streak ${plural(streak, "день", "дня", "дней")} 🔥" else ""
                    Notifier.show(context, id.hashCode(), Notifier.CH_REMIND, "${h.emoji} ${h.name}", "Самое время заняться.$tail")
                }
                Notifier.reschedule(context, Store.state.value)
            }
            Notifier.ACTION_EVENING -> {
                val s = Store.act().s
                val v = Engine.dayView(s, today)
                if (v.scheduled > 0 && !v.goalMet && today !in s.manualFreezeDays) {
                    val streak = Engine.streakThrough(s, today - 1)
                    val left = v.required - v.done
                    val text = "Осталось ${left} ${plural(left, "задача", "задачи", "задач")} до цели дня."
                    if (streak > 0) {
                        Notifier.show(context, 7001, Notifier.CH_REMIND, "🔥 Стрик $streak ${plural(streak, "день", "дня", "дней")} под угрозой!", "$text Не дай Искорке погаснуть!")
                    } else {
                        Notifier.show(context, 7001, Notifier.CH_REMIND, "✨ Ещё не поздно", "$text Зажги новый стрик сегодня!")
                    }
                }
                Notifier.reschedule(context, Store.state.value)
            }
            Notifier.ACTION_TIMER -> {
                val s0 = Store.state.value
                val t = s0.timer ?: return
                val h = Engine.habit(s0, t.habitId)
                var minutes = 0
                Store.act { minutes = Engine.finishTimer(it, System.currentTimeMillis(), capToGoal = true) }
                Store.flush()
                if (h != null && minutes > 0) {
                    Notifier.show(context, 7002, Notifier.CH_TIMER, "⏱ Время вышло!", "${h.emoji} ${h.name}: +$minutes мин. Цель на сегодня выполнена 💪")
                }
            }
        }
    }
}
