package app.iskra.notify

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import app.iskra.data.Store

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Store.init(context)
        Notifier.reschedule(context, Store.state.value)
    }
}
