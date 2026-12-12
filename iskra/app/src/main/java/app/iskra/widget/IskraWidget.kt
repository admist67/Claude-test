package app.iskra.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import app.iskra.MainActivity
import app.iskra.R
import app.iskra.data.AppState
import app.iskra.data.Bosses
import app.iskra.data.Content
import app.iskra.data.Engine
import app.iskra.data.HabitType
import app.iskra.data.Mood
import app.iskra.data.Now
import app.iskra.data.Store
import app.iskra.data.Stages
import app.iskra.data.daysWord
import app.iskra.data.formatQty
import app.iskra.data.tr
import app.iskra.ui.components.mascotBitmap
import java.time.LocalDate
import java.time.ZoneId

/** Home-screen widget: the mascot with the streak, the weekly boss and today's tasks as tiles, with one-tap check-off. */
class IskraWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        Store.init(context)
        // settle days that ended while the app was closed, so the widget never shows yesterday
        if (Store.state.value.onboarded) Store.act()
        manager.updateAppWidget(ids, build(context, Store.state.value))
        scheduleMidnight(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_REFRESH) {
            Store.init(context)
            if (Store.state.value.onboarded) Store.act()
            updateAll(context)
            return
        }
        super.onReceive(context, intent)
    }

    companion object {
        const val ACTION_TAP = "app.iskra.widget.TAP"
        const val ACTION_REFRESH = "app.iskra.widget.REFRESH"
        const val EXTRA_HABIT = "habit"
        private const val PER_ROW = 5
        private const val TILES = 10

        private val tileRowIds = intArrayOf(R.id.w_row0, R.id.w_row1)
        private val tileIds = intArrayOf(R.id.c0, R.id.c1, R.id.c2, R.id.c3, R.id.c4, R.id.c5, R.id.c6, R.id.c7, R.id.c8, R.id.c9)
        private val emojiIds = intArrayOf(
            R.id.c0_emoji, R.id.c1_emoji, R.id.c2_emoji, R.id.c3_emoji, R.id.c4_emoji,
            R.id.c5_emoji, R.id.c6_emoji, R.id.c7_emoji, R.id.c8_emoji, R.id.c9_emoji,
        )
        private val progIds = intArrayOf(
            R.id.c0_prog, R.id.c1_prog, R.id.c2_prog, R.id.c3_prog, R.id.c4_prog,
            R.id.c5_prog, R.id.c6_prog, R.id.c7_prog, R.id.c8_prog, R.id.c9_prog,
        )
        private val iconIds = intArrayOf(
            R.id.c0_icon, R.id.c1_icon, R.id.c2_icon, R.id.c3_icon, R.id.c4_icon,
            R.id.c5_icon, R.id.c6_icon, R.id.c7_icon, R.id.c8_icon, R.id.c9_icon,
        )

        /** Redraws every placed widget. Safe to call from any thread. */
        fun updateAll(context: Context) {
            runCatching {
                val mgr = AppWidgetManager.getInstance(context) ?: return
                val ids = mgr.getAppWidgetIds(ComponentName(context, IskraWidget::class.java))
                if (ids.isEmpty()) return
                mgr.updateAppWidget(ids, build(context, Store.state.value))
                scheduleMidnight(context)
            }
        }

        private fun openApp(context: Context, code: Int, habitId: String? = null): PendingIntent {
            val i = Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            if (habitId != null) i.putExtra(MainActivity.EXTRA_FOCUS_HABIT, habitId)
            return PendingIntent.getActivity(context, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        }

        private fun tap(context: Context, code: Int, habitId: String): PendingIntent {
            val i = Intent(context, WidgetActionReceiver::class.java).setAction(ACTION_TAP).putExtra(EXTRA_HABIT, habitId)
            return PendingIntent.getBroadcast(context, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        }

        /** Wakes the widget just after midnight so the new day's tasks show up. Inexact on purpose. */
        private fun scheduleMidnight(context: Context) {
            val am = context.getSystemService(AlarmManager::class.java) ?: return
            val zone = ZoneId.systemDefault()
            val at = LocalDate.now(zone).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli() + 60_000
            val i = Intent(context, IskraWidget::class.java).setAction(ACTION_REFRESH)
            val pi = PendingIntent.getBroadcast(context, 900, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            runCatching { am.set(AlarmManager.RTC, at, pi) }
        }

        /** A still frame of the mascot, sized for the widget header. Null if drawing fails on an odd device. */
        private fun mascot(context: Context, stage: Int, accessories: List<String>, mood: Mood) = runCatching {
            val px = (48 * context.resources.displayMetrics.density).toInt().coerceIn(64, 256)
            mascotBitmap(stage, accessories, mood, px)
        }.getOrNull()

        fun build(context: Context, s: AppState): RemoteViews {
            val v = RemoteViews(context.packageName, R.layout.widget_today)
            v.setOnClickPendingIntent(R.id.widget_header, openApp(context, 1))
            v.setOnClickPendingIntent(R.id.w_boss, openApp(context, 3))
            v.setOnClickPendingIntent(R.id.w_empty, openApp(context, 4))
            v.setOnClickPendingIntent(R.id.w_more, openApp(context, 5))

            if (!s.onboarded) {
                mascot(context, 2, emptyList(), Mood.CALM)?.let { v.setImageViewBitmap(R.id.w_mascot, it) }
                v.setTextViewText(R.id.w_streak, tr("Іскра", "Искра", "Iskra"))
                v.setTextViewText(R.id.w_streak_label, tr("Відкрий застосунок, щоб почати", "Открой приложение, чтобы начать", "Open the app to begin"))
                v.setViewVisibility(R.id.w_boss, View.GONE)
                tileRowIds.forEach { v.setViewVisibility(it, View.GONE) }
                v.setViewVisibility(R.id.w_more, View.GONE)
                v.setTextViewText(R.id.w_empty, tr("Створи першу звичку 🌱", "Создай первую привычку 🌱", "Create your first habit 🌱"))
                v.setViewVisibility(R.id.w_empty, View.VISIBLE)
                return v
            }

            val now = Now.current()
            val today = now.day
            val streak = Engine.currentStreak(s, today)

            mascot(context, Stages.of(streak).index, s.equipped.accessories, Engine.mood(s, now))
                ?.let { v.setImageViewBitmap(R.id.w_mascot, it) }
            v.setTextViewText(R.id.w_streak, "$streak")
            v.setTextColor(R.id.w_streak, if (streak > 0) 0xFFFF8A3D.toInt() else 0x99FFFFFF.toInt())
            v.setTextViewText(
                R.id.w_streak_label,
                if (streak > 0) daysWord(streak) + tr(" поспіль", " подряд", " in a row") else tr("запали стрік сьогодні", "зажги стрик сегодня", "light a streak today"),
            )
            val b = s.boss
            if (b != null && b.weekStart == Engine.weekStart(today) && (b.maxHp > 0 || b.defeated)) {
                val boss = Bosses.of(b.index)
                if (b.defeated) {
                    v.setTextViewText(R.id.w_boss_name, "🏆 " + tr("${boss.name} переможено!", "${boss.name} повержен!", "${boss.name} defeated!"))
                    v.setTextColor(R.id.w_boss_name, 0xFFFFC83D.toInt())
                    v.setViewVisibility(R.id.w_boss_bar, View.GONE)
                } else {
                    v.setTextViewText(R.id.w_boss_name, "${boss.emoji} ${boss.name}")
                    v.setTextColor(R.id.w_boss_name, 0xFFFF8FA3.toInt())
                    v.setProgressBar(R.id.w_boss_bar, b.maxHp.coerceAtLeast(1), b.hp.coerceIn(0, b.maxHp), false)
                    v.setViewVisibility(R.id.w_boss_bar, View.VISIBLE)
                }
                v.setViewVisibility(R.id.w_boss, View.VISIBLE)
            } else {
                v.setViewVisibility(R.id.w_boss, View.GONE)
            }

            // tiles keep the list order; only when some do not fit, the ones still to do go first
            val scheduled = Engine.scheduled(s, today)
            val habits = if (scheduled.size > TILES) scheduled.sortedBy { Engine.isDone(s, today, it.id) } else scheduled
            tileRowIds.forEachIndexed { r, id -> v.setViewVisibility(id, if (habits.size > r * PER_ROW) View.VISIBLE else View.GONE) }
            for (i in 0 until TILES) {
                val h = habits.getOrNull(i)
                if (h == null) {
                    // keep the empty slot's width so the tiles stay square-ish and aligned
                    v.setViewVisibility(tileIds[i], View.INVISIBLE)
                    continue
                }
                val e = Engine.entry(s, today, h.id)
                val done = e?.done == true
                val progress = e?.progress ?: 0.0
                v.setViewVisibility(tileIds[i], View.VISIBLE)
                v.setTextViewText(emojiIds[i], h.emoji)
                v.setContentDescription(tileIds[i], h.name)
                v.setInt(tileIds[i], "setBackgroundResource", if (done) R.drawable.widget_tile_done_bg else R.drawable.widget_tile_bg)
                val text = when {
                    done -> ""
                    h.type == HabitType.COUNT -> "${formatQty(progress)} / ${formatQty(h.goal)}"
                    h.type == HabitType.TIMER -> "${progress.toInt()} / ${h.goalMinutes}"
                    else -> ""
                }
                if (text.isEmpty()) {
                    v.setViewVisibility(progIds[i], View.GONE)
                    v.setImageViewResource(iconIds[i], if (done) R.drawable.widget_check_on else R.drawable.widget_check_off)
                    v.setViewVisibility(iconIds[i], View.VISIBLE)
                } else {
                    v.setTextViewText(progIds[i], text)
                    v.setTextColor(progIds[i], Content.habitColors[h.colorIndex.mod(Content.habitColors.size)].toInt())
                    v.setViewVisibility(progIds[i], View.VISIBLE)
                    v.setViewVisibility(iconIds[i], View.GONE)
                }
                val action = when {
                    h.type == HabitType.TIMER -> openApp(context, 200 + i, h.id)
                    h.type == HabitType.COUNT && done -> openApp(context, 200 + i)
                    else -> tap(context, 100 + i, h.id)
                }
                v.setOnClickPendingIntent(tileIds[i], action)
            }
            val extra = habits.size - TILES
            if (extra > 0) {
                v.setTextViewText(R.id.w_more, tr("і ще $extra", "и ещё $extra", "and $extra more"))
                v.setViewVisibility(R.id.w_more, View.VISIBLE)
            } else {
                v.setViewVisibility(R.id.w_more, View.GONE)
            }
            if (habits.isEmpty()) {
                v.setTextViewText(
                    R.id.w_empty,
                    if (Engine.activeHabits(s).isEmpty()) tr("Додай першу звичку 🌱", "Добавь первую привычку 🌱", "Add your first habit 🌱")
                    else tr("На сьогодні задач немає 🌴", "На сегодня задач нет 🌴", "Nothing scheduled today 🌴"),
                )
                v.setViewVisibility(R.id.w_empty, View.VISIBLE)
            } else {
                v.setViewVisibility(R.id.w_empty, View.GONE)
            }
            return v
        }
    }
}
