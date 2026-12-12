package app.iskra.ui

import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.ShoppingCart
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import app.iskra.data.AppState
import app.iskra.data.L
import app.iskra.data.Now
import app.iskra.data.Store
import app.iskra.ui.components.ConfettiLayer
import app.iskra.ui.components.ConfettiState
import app.iskra.ui.components.LocalConfetti
import app.iskra.ui.components.bounceClick
import app.iskra.ui.screens.AwardsScreen
import app.iskra.ui.screens.EditorScreen
import app.iskra.ui.screens.EventsOverlay
import app.iskra.ui.screens.FocusScreen
import app.iskra.ui.screens.HabitDetailSheet
import app.iskra.ui.screens.OnboardingScreen
import app.iskra.ui.screens.ProfileScreen
import app.iskra.ui.screens.SettingsScreen
import app.iskra.ui.screens.ShopScreen
import app.iskra.ui.screens.TodayScreen
import app.iskra.ui.theme.IskraTheme
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import kotlinx.coroutines.delay

sealed class Screen {
    data class Editor(val habitId: String?) : Screen()
    data class Focus(val habitId: String) : Screen()
    data object Settings : Screen()
}

class Nav(
    val open: (Screen) -> Unit,
    val close: () -> Unit,
    val tab: (Int) -> Unit,
    val detail: (String) -> Unit,
)

@Composable
fun AppRoot() {
    val s by Store.state.collectAsStateWithLifecycle()
    val events by Store.events.collectAsStateWithLifecycle()
    IskraTheme(s.settings.themeMode, s.equipped.theme) {
        val p = pal
        val view = LocalView.current
        SideEffect {
            app.iskra.sound.Sfx.enabled = s.settings.sounds
            val window = (view.context as? Activity)?.window ?: return@SideEffect
            val c = WindowCompat.getInsetsController(window, view)
            c.isAppearanceLightStatusBars = !p.dark
            c.isAppearanceLightNavigationBars = !p.dark
        }
        val confetti = remember { ConfettiState() }
        LaunchedEffect(Unit) {
            var day = Now.current().day
            while (true) {
                delay(20_000)
                val d = Now.current().day
                if (d != day) {
                    day = d
                    Store.act()
                }
            }
        }
        CompositionLocalProvider(LocalConfetti provides confetti) {
            Box(Modifier.fillMaxSize().background(p.bg)) {
                AnimatedContent(
                    targetState = s.onboarded,
                    transitionSpec = { fadeIn(tween(500)) togetherWith fadeOut(tween(300)) },
                    label = "root",
                ) { onboarded ->
                    if (onboarded) MainScaffold(s) else OnboardingScreen()
                }
                EventsOverlay(events, s)
                ConfettiLayer(confetti)
            }
        }
    }
}

@Composable
private fun MainScaffold(s: AppState) {
    var tab by rememberSaveable { mutableIntStateOf(0) }
    var screen by remember { mutableStateOf<Screen?>(null) }
    var lastScreen by remember { mutableStateOf<Screen?>(null) }
    var detailId by remember { mutableStateOf<String?>(null) }
    val nav = remember {
        Nav(
            open = { screen = it; lastScreen = it },
            close = { screen = null },
            tab = { tab = it },
            detail = { detailId = it },
        )
    }
    // a tap on a timer task in the home-screen widget opens its focus screen
    val focusRequest by Store.focusRequest.collectAsStateWithLifecycle()
    LaunchedEffect(focusRequest) {
        val id = focusRequest ?: return@LaunchedEffect
        Store.focusRequest.value = null
        if (s.habits.any { it.id == id && !it.archived }) {
            tab = 0
            detailId = null
            nav.open(Screen.Focus(id))
        }
    }
    BackHandler(enabled = screen != null) { screen = null }
    BackHandler(enabled = screen == null && tab != 0) { tab = 0 }

    Box(Modifier.fillMaxSize()) {
        AnimatedContent(
            targetState = tab,
            transitionSpec = {
                (fadeIn(tween(260)) + slideInVertically(tween(320)) { it / 30 }) togetherWith fadeOut(tween(140))
            },
            label = "tabs",
        ) { t ->
            when (t) {
                0 -> TodayScreen(s, nav)
                1 -> AwardsScreen(s)
                2 -> ShopScreen(s)
                else -> ProfileScreen(s, nav)
            }
        }
        val unseen = s.unlocked.keys.count { it !in s.seenAchievements }
        BottomBar(
            tab = tab,
            badge = unseen,
            modifier = Modifier.align(Alignment.BottomCenter),
            onSelect = { tab = it },
        )
        AnimatedVisibility(
            visible = screen != null,
            enter = slideInVertically(tween(380)) { it / 3 } + fadeIn(tween(300)),
            exit = slideOutVertically(tween(300)) { it / 3 } + fadeOut(tween(220)),
        ) {
            Box(Modifier.fillMaxSize().background(pal.bg)) {
                when (val sc = screen ?: lastScreen) {
                    is Screen.Editor -> EditorScreen(s, sc.habitId, nav)
                    is Screen.Focus -> FocusScreen(s, sc.habitId, nav)
                    Screen.Settings -> SettingsScreen(s, nav)
                    null -> Unit
                }
            }
        }
        detailId?.let { id ->
            HabitDetailSheet(s, id, nav, onDismiss = { detailId = null })
        }
    }
}

private class TabItem(val label: L, val icon: ImageVector) {
    val title: String get() = label.s
}

private val tabs = listOf(
    TabItem(L("Сьогодні", "Сегодня", "Today"), Icons.Rounded.Home),
    TabItem(L("Нагороди", "Награды", "Awards"), Icons.Rounded.Star),
    TabItem(L("Магазин", "Магазин", "Shop"), Icons.Rounded.ShoppingCart),
    TabItem(L("Профіль", "Профиль", "Profile"), Icons.Rounded.Person),
)

@Composable
private fun BottomBar(tab: Int, badge: Int, modifier: Modifier = Modifier, onSelect: (Int) -> Unit) {
    val p = pal
    Box(
        modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = 18.dp, vertical = 10.dp),
    ) {
        Row(
            Modifier
                .fillMaxWidth()
                .shadow(24.dp, RoundedCornerShape(28.dp), ambientColor = Color.Black, spotColor = Color.Black)
                .clip(RoundedCornerShape(28.dp))
                .background(p.surface)
                .border(1.dp, p.outline, RoundedCornerShape(28.dp))
                .padding(6.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            tabs.forEachIndexed { i, item ->
                val selected = i == tab
                val bg by animateColorAsState(if (selected) p.primary.copy(alpha = 0.16f) else Color.Transparent, label = "tabBg")
                val fg by animateColorAsState(if (selected) p.primary else p.textFaint, label = "tabFg")
                val scale by animateFloatAsState(if (selected) 1.1f else 1f, spring(dampingRatio = Spring.DampingRatioMediumBouncy), label = "tabScale")
                Column(
                    Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(22.dp))
                        .background(bg)
                        .bounceClick { onSelect(i) }
                        .padding(vertical = 8.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Box {
                        Icon(
                            item.icon, contentDescription = item.title, tint = fg,
                            modifier = Modifier.size(24.dp).graphicsLayer { scaleX = scale; scaleY = scale },
                        )
                        if (i == 1 && badge > 0) {
                            androidx.compose.animation.AnimatedVisibility(visible = true, enter = scaleIn(), modifier = Modifier.align(Alignment.TopEnd).offset(x = 8.dp, y = (-4).dp)) {
                                Box(
                                    Modifier.size(16.dp).clip(CircleShape).background(p.danger),
                                    contentAlignment = Alignment.Center,
                                ) { Text("$badge", style = T.tiny, color = Color.White) }
                            }
                        }
                    }
                    Box(Modifier.height(2.dp))
                    Text(item.title, style = T.tiny, color = fg)
                }
            }
        }
    }
}
