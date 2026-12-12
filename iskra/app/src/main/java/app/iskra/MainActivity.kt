package app.iskra

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import app.iskra.data.Store
import app.iskra.ui.AppRoot

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
        )
        super.onCreate(savedInstanceState)
        Store.init(this)
        handle(intent)
        setContent { AppRoot() }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handle(intent)
    }

    private fun handle(intent: Intent?) {
        val id = intent?.getStringExtra(EXTRA_FOCUS_HABIT) ?: return
        intent.removeExtra(EXTRA_FOCUS_HABIT)
        Store.focusRequest.value = id
    }

    companion object {
        const val EXTRA_FOCUS_HABIT = "focus_habit"
    }

    override fun onResume() {
        super.onResume()
        // settle days that ended while the app was closed (freezes, broken streaks)
        Store.act()
    }

    override fun onStop() {
        super.onStop()
        Store.flush()
    }
}
