package app.iskra

import android.app.Application
import app.iskra.data.Store
import app.iskra.notify.Notifier

class IskraApp : Application() {
    override fun onCreate() {
        super.onCreate()
        Store.init(this)
        Notifier.createChannels(this)
        Store.onSaved = { ctx, s -> Notifier.reschedule(ctx, s) }
    }
}
