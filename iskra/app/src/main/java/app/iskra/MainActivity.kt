package app.iskra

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
        setContent { AppRoot() }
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
