package app.iskra.ui.screens

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.Content
import app.iskra.data.Entry
import app.iskra.data.Habit
import app.iskra.data.HabitType
import app.iskra.data.formatQty
import app.iskra.data.tr
import app.iskra.ui.components.LocalConfetti
import app.iskra.ui.components.RingProgress
import app.iskra.ui.components.RoundIconButton
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties

fun habitColor(index: Int): Color = Color(Content.habitColors[index.mod(Content.habitColors.size)])
fun habitColor(h: Habit): Color = habitColor(h.colorIndex)

/** Scrollable page with room for the status bar on top and the floating tab bar below. */
@Composable
fun Page(modifier: Modifier = Modifier, bottom: Dp = 120.dp, content: @Composable ColumnScope.() -> Unit) {
    Column(
        modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .statusBarsPadding()
            .padding(horizontal = 20.dp),
    ) {
        Spacer(Modifier.height(12.dp))
        content()
        Spacer(Modifier.navigationBarsPadding().height(bottom))
    }
}

@Composable
fun TopBar(title: String, onClose: () -> Unit, trailing: @Composable () -> Unit = {}) {
    Row(
        Modifier.fillMaxWidth().padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        RoundIconButton(Icons.Rounded.Close, onClick = onClose)
        Text(title, style = T.h2, modifier = Modifier.weight(1f).padding(horizontal = 14.dp), maxLines = 1, overflow = TextOverflow.Ellipsis)
        trailing()
    }
}

fun habitSubtitle(h: Habit, e: Entry?, streak: Int): String {
    val main = when (h.type) {
        HabitType.CHECK -> if (e?.done == true) tr("Виконано", "Выполнено", "Done") else tr("Позначка", "Отметка", "Check-off")
        HabitType.TIMER -> "${formatQty(e?.progress ?: 0.0)} / ${h.goalMinutes} ${tr("хв", "мин", "min")}"
        HabitType.COUNT -> "${formatQty(e?.progress ?: 0.0)} / ${formatQty(h.goal)}${if (h.unit.isNotBlank()) " " + h.unit else ""}"
    }
    return if (streak > 0) "$main · 🔥 $streak" else main
}

/** A habit row on the Today screen: progress ring, title, one big action, and a "+N ✦" pop on completion. */
@Composable
fun HabitCard(
    h: Habit,
    e: Entry?,
    streak: Int,
    timerRunning: Boolean,
    onAction: () -> Unit,
    onLongPress: () -> Unit,
) {
    val p = pal
    val color = habitColor(h)
    val done = e?.done == true
    val progress = if (done) 1f else ((e?.progress ?: 0.0) / h.goal).toFloat()
    val bg by animateColorAsState(if (done) color.copy(alpha = if (p.dark) 0.16f else 0.12f) else p.surface, tween(400), label = "cardBg")
    val confetti = LocalConfetti.current
    var buttonCenter by remember { mutableStateOf(Offset.Zero) }
    val pop = remember { Animatable(0f) }
    var shownCoins by remember { mutableStateOf(0) }
    var wasDone by remember { mutableStateOf(done) }
    LaunchedEffect(done) {
        if (done && !wasDone) {
            shownCoins = e?.coins ?: 0
            confetti.colors = listOf(color, p.secondary, p.gold, Color.White)
            confetti.burst(buttonCenter, count = 26, power = 0.7f)
            pop.snapTo(0f)
            pop.animateTo(1f, tween(1100, easing = FastOutSlowInEasing))
        }
        wasDone = done
    }

    Box {
        Row(
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(24.dp))
                .background(bg)
                .border(1.dp, if (done) color.copy(alpha = 0.35f) else p.outline.copy(alpha = 0.6f), RoundedCornerShape(24.dp))
                .bounceClick(scaleDown = 0.97f, onLongClick = onLongPress, onClick = onAction)
                .padding(horizontal = 14.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            RingProgress(progress, Modifier.size(54.dp), stroke = 4.dp, brush = SolidColor(color), track = color.copy(alpha = 0.15f)) {
                Text(h.emoji, fontSize = 24.sp)
            }
            Column(Modifier.weight(1f).padding(horizontal = 14.dp)) {
                Text(h.name, style = T.title, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Spacer(Modifier.height(2.dp))
                Text(habitSubtitle(h, e, streak), style = T.caption, color = p.textDim)
            }
            ActionButton(h, done, timerRunning, color, Modifier.onGloballyPositioned { buttonCenter = it.boundsInRoot().center })
        }
        if (pop.value in 0.001f..0.999f) {
            Text(
                "+$shownCoins ✦",
                style = T.title,
                color = p.gold,
                modifier = Modifier
                    .align(Alignment.CenterEnd)
                    .padding(end = 18.dp)
                    .offset(y = (-14 - 46 * pop.value).dp)
                    .graphicsLayer {
                        alpha = if (pop.value < 0.7f) 1f else (1f - pop.value) / 0.3f
                        val sc = 0.8f + 0.4f * minOf(1f, pop.value * 4f)
                        scaleX = sc
                        scaleY = sc
                    },
            )
        }
    }
}

@Composable
private fun ActionButton(h: Habit, done: Boolean, timerRunning: Boolean, color: Color, modifier: Modifier) {
    val p = pal
    val scale by animateFloatAsState(if (done) 1f else 0.9f, spring(dampingRatio = Spring.DampingRatioHighBouncy, stiffness = Spring.StiffnessMediumLow), label = "act")
    Box(
        modifier
            .size(44.dp)
            .graphicsLayer { scaleX = scale; scaleY = scale }
            .clip(CircleShape)
            .background(if (done) color else color.copy(alpha = 0.14f))
            .then(if (!done && h.type == HabitType.CHECK) Modifier.border(2.dp, color.copy(alpha = 0.5f), CircleShape) else Modifier),
        contentAlignment = Alignment.Center,
    ) {
        when {
            done -> Icon(Icons.Rounded.Check, null, tint = Color.White, modifier = Modifier.size(24.dp))
            h.type == HabitType.TIMER -> if (timerRunning) PauseGlyph(color, 16.dp) else PlayGlyph(color, 16.dp)
            h.type == HabitType.COUNT -> {
                val step = "+" + formatQty(h.tapStep)
                Text(step, style = if (step.length > 3) T.tiny else T.label, color = color, maxLines = 1)
            }
            else -> Unit
        }
    }
}

@Composable
fun PlayGlyph(color: Color, size: Dp) {
    Canvas(Modifier.size(size)) {
        val path = Path().apply {
            moveTo(this@Canvas.size.width * 0.2f, 0f)
            lineTo(this@Canvas.size.width, this@Canvas.size.height / 2)
            lineTo(this@Canvas.size.width * 0.2f, this@Canvas.size.height)
            close()
        }
        drawPath(path, color)
    }
}

@Composable
fun PauseGlyph(color: Color, size: Dp) {
    Canvas(Modifier.size(size)) {
        val w = this.size.width * 0.32f
        drawRoundRect(color, topLeft = Offset(this.size.width * 0.08f, 0f), size = Size(w, this.size.height), cornerRadius = CornerRadius(w / 3))
        drawRoundRect(color, topLeft = Offset(this.size.width * 0.6f, 0f), size = Size(w, this.size.height), cornerRadius = CornerRadius(w / 3))
    }
}

@Composable
fun StopGlyph(color: Color, size: Dp) {
    Canvas(Modifier.size(size)) {
        drawRoundRect(color, size = this.size, cornerRadius = CornerRadius(this.size.width * 0.22f))
    }
}

@Composable
fun SettingRow(
    title: String,
    subtitle: String? = null,
    emoji: String? = null,
    onClick: (() -> Unit)? = null,
    trailing: @Composable () -> Unit = {},
) {
    val p = pal
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .then(if (onClick != null) Modifier.bounceClick(scaleDown = 0.98f, onClick = onClick) else Modifier)
            .padding(vertical = 12.dp, horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        if (emoji != null) {
            Box(Modifier.size(40.dp).clip(RoundedCornerShape(12.dp)).background(p.surface2), contentAlignment = Alignment.Center) {
                Text(emoji, fontSize = 19.sp)
            }
        }
        Column(Modifier.weight(1f)) {
            Text(title, style = T.title)
            if (subtitle != null) Text(subtitle, style = T.caption, color = p.textDim)
        }
        trailing()
    }
}

/** A centered card in its own window, above everything including the tab bar. */
@Composable
fun DialogShell(onDismiss: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    val p = pal
    Dialog(onDismissRequest = onDismiss, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Column(
            Modifier
                .padding(26.dp)
                .clip(RoundedCornerShape(28.dp))
                .background(p.surface)
                .padding(22.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            content = content,
        )
    }
}
