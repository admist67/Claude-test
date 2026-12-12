package app.iskra.widget

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import app.iskra.data.Engine
import app.iskra.data.HabitType
import app.iskra.data.Store

/** Handles a tap on a task row in the widget: toggles a checkbox task or adds one step to a counter. */
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != IskraWidget.ACTION_TAP) return
        val id = intent.getStringExtra(IskraWidget.EXTRA_HABIT) ?: return
        Store.init(context)
        val h = Engine.habit(Store.state.value, id) ?: return
        Store.act { tx ->
            when (h.type) {
                HabitType.CHECK -> Engine.toggleCheck(tx, id)
                HabitType.COUNT -> Engine.tapCounter(tx, id)
                HabitType.TIMER -> Unit
            }
        }
        Store.flush()
        IskraWidget.updateAll(context)
    }
}
