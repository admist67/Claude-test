package app.iskra

import android.app.Application
import app.iskra.data.Store
import app.iskra.notify.Notifier
import app.iskra.sound.Sfx
import app.iskra.widget.IskraWidget

class IskraApp : Application() {
    override fun onCreate() {
        super.onCreate()
        Store.init(this)
        Notifier.createChannels(this)
        Sfx.init(this)
        Sfx.enabled = Store.state.value.settings.sounds
        Store.onSaved = { ctx, s ->
            Notifier.reschedule(ctx, s)
            IskraWidget.updateAll(ctx)
        }
    }
}
