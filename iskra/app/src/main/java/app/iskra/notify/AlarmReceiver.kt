package app.iskra.notify

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import app.iskra.data.Engine
import app.iskra.data.Now
import app.iskra.data.Store
import app.iskra.data.daysText
import app.iskra.data.mascotName
import app.iskra.data.pf
import app.iskra.data.tr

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
                    val tail = if (streak > 0) " " + tr("Серія: ", "Серия: ", "Streak: ") + daysText(streak) + " 🔥" else ""
                    Notifier.show(context, id.hashCode(), Notifier.CH_REMIND, "${h.emoji} ${h.name}", tr("Саме час узятися.", "Самое время заняться.", "Now's the time.") + tail)
                }
                Notifier.reschedule(context, Store.state.value)
            }
            Notifier.ACTION_EVENING -> {
                val s = Store.act().s
                val v = Engine.dayView(s, today)
                if (v.scheduled > 0 && !v.goalMet && today !in s.manualFreezeDays) {
                    val streak = Engine.streakThrough(s, today - 1)
                    val left = v.required - v.done
                    val text = tr(
                        "Залишилося $left ${pf(left, "задача|задачі|задач")} до цілі дня.",
                        "Осталось $left ${pf(left, "задача|задачи|задач")} до цели дня.",
                        "$left ${pf(left, "task|tasks")} left for today's goal.",
                    )
                    if (streak > 0) {
                        Notifier.show(
                            context, 7001, Notifier.CH_REMIND,
                            tr("🔥 Стрік ${daysText(streak)} під загрозою!", "🔥 Стрик ${daysText(streak)} под угрозой!", "🔥 Your ${streak}-day streak is at risk!"),
                            text + " " + tr("Не дай Іскорці згаснути!", "Не дай Искорке погаснуть!", "Don't let $mascotName go out!"),
                        )
                    } else {
                        Notifier.show(
                            context, 7001, Notifier.CH_REMIND,
                            tr("✨ Ще не пізно", "✨ Ещё не поздно", "✨ It's not too late"),
                            text + " " + tr("Запали новий стрік сьогодні!", "Зажги новый стрик сегодня!", "Light a new streak today!"),
                        )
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
                    Notifier.show(
                        context, 7002, Notifier.CH_TIMER,
                        tr("⏱ Час вийшов!", "⏱ Время вышло!", "⏱ Time's up!"),
                        "${h.emoji} ${h.name}: +$minutes " + tr("хв. Ціль на сьогодні виконано 💪", "мин. Цель на сегодня выполнена 💪", "min. Today's goal is done 💪"),
                    )
                }
            }
        }
    }
}
