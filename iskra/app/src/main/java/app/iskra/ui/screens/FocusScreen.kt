package app.iskra.ui.screens

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.Now
import app.iskra.data.Store
import app.iskra.data.formatMinutes
import app.iskra.data.tr
import app.iskra.sound.Sfx
import app.iskra.ui.Nav
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.LocalConfetti
import app.iskra.ui.components.bounceClick
import app.iskra.ui.components.rememberHaptic
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import kotlinx.coroutines.delay
import kotlin.math.max

private fun clock(ms: Long): String {
    val total = max(0L, ms) / 1000
    val h = total / 3600
    val m = (total % 3600) / 60
    val s = total % 60
    return if (h > 0) "%d:%02d:%02d".format(h, m, s) else "%02d:%02d".format(m, s)
}

/** Full-screen focus timer for a timed habit. Keeps running in the background; an alarm fires at the goal. */
@Composable
fun FocusScreen(s: AppState, habitId: String, nav: Nav) {
    val p = pal
    val h = Engine.habit(s, habitId)
    if (h == null) {
        LaunchedEffect(Unit) { nav.close() }
        return
    }
    val today = Now.current().day
    val color = habitColor(h)
    val haptic = rememberHaptic()
    val confetti = LocalConfetti.current
    val timer = s.timer?.takeIf { it.habitId == h.id }
    val otherTimer = s.timer?.takeIf { it.habitId != h.id }
    val entry = Engine.entry(s, today, h.id)
    val doneMin: Double = entry?.progress ?: 0.0
    var nowMs by remember { mutableLongStateOf(System.currentTimeMillis()) }
    var celebrate by remember { mutableStateOf(false) }
    var manual by remember { mutableStateOf(false) }

    LaunchedEffect(timer?.running) {
        while (true) {
            nowMs = System.currentTimeMillis()
            val st = Store.state.value
            val t = st.timer
            if (t != null && t.running && t.habitId == h.id) {
                val goalLeft = h.goal - (Engine.entry(st, Now.current().day, h.id)?.progress ?: 0.0)
                if (goalLeft > 0 && Engine.timerRemainingMs(st, Now.current().day, nowMs) <= 0) {
                    Store.act { Engine.finishTimer(it, nowMs, capToGoal = true) }
                    Sfx.play(Sfx.S.TIMER_END)
                    if (st.settings.haptics) haptic(true)
                    confetti.colors = listOf(color, p.secondary, p.gold, Color.White)
                    confetti.rain(120)
                    celebrate = true
                }
            }
            delay(250)
        }
    }

    val elapsed = timer?.elapsedMs(nowMs) ?: 0L
    val goalMs = (h.goal * 60_000.0).toLong()
    val doneMs = (doneMin * 60_000.0).toLong() + elapsed
    val remaining = goalMs - doneMs
    val progress = (doneMs.toFloat() / goalMs).coerceIn(0f, 1f)
    val running = timer?.running == true
    val inf = rememberInfiniteTransition(label = "focus")
    val breath by inf.animateFloat(0.92f, 1.06f, infiniteRepeatable(tween(2400), RepeatMode.Reverse), label = "breath")
    val breathScale by animateFloatAsState(if (running) breath else 1f, label = "breathScale")

    Box(
        Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(color.copy(alpha = if (p.dark) 0.28f else 0.18f), p.bg, p.bg))),
    ) {
        Column(
            Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .navigationBarsPadding()
                .padding(horizontal = 20.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            TopBar(tr("Фокус", "Фокус", "Focus"), onClose = { nav.close() })
            Gap(12.dp)
            Text(h.emoji, fontSize = 44.sp)
            Text(h.name, style = T.h1, textAlign = TextAlign.Center)
            Text(tr("Сьогодні", "Сегодня", "Today") + ": ${doneMin.toInt()} / ${formatMinutes(h.goalMinutes)}", style = T.label, color = p.textDim)
            Spacer(Modifier.weight(1f))

            Box(Modifier.size(290.dp), contentAlignment = Alignment.Center) {
                Box(
                    Modifier
                        .size(230.dp)
                        .graphicsLayer { scaleX = breathScale; scaleY = breathScale }
                        .clip(CircleShape)
                        .background(Brush.radialGradient(listOf(color.copy(alpha = 0.32f), Color.Transparent))),
                )
                val anim by animateFloatAsState(progress, tween(400), label = "focusRing")
                Canvas(Modifier.fillMaxSize()) {
                    val w = 14.dp.toPx()
                    val sz = Size(size.width - w, size.height - w)
                    drawArc(color.copy(alpha = 0.14f), -90f, 360f, false, Offset(w / 2, w / 2), sz, style = Stroke(w))
                    drawArc(
                        Brush.sweepGradient(listOf(color.copy(alpha = 0.6f), color, p.secondary, color.copy(alpha = 0.6f))),
                        -90f, 360f * anim, false, Offset(w / 2, w / 2), sz, style = Stroke(w, cap = StrokeCap.Round),
                    )
                }
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        if (remaining > 0) clock(remaining) else "+" + clock(-remaining),
                        style = T.display.copy(fontSize = 54.sp),
                    )
                    Text(
                        when {
                            remaining <= 0 -> tr("ціль виконано", "цель выполнена", "goal reached")
                            running -> tr("залишилось", "осталось", "left")
                            timer != null -> tr("пауза", "пауза", "paused")
                            else -> tr("до цілі", "до цели", "to go")
                        },
                        style = T.label, color = p.textDim,
                    )
                    if (timer != null && elapsed > 0) {
                        Gap(4.dp)
                        Text(tr("сесія", "сессия", "session") + " ${clock(elapsed)}", style = T.caption, color = p.textFaint)
                    }
                }
            }

            Spacer(Modifier.weight(1f))
            if (otherTimer != null) {
                val other = Engine.habit(s, otherTimer.habitId)
                Text(
                    tr(
                        "Зараз іде таймер «${other?.name ?: ""}». Заверши його, щоб почати цей.",
                        "Сейчас идёт таймер «${other?.name ?: ""}». Завершите его, чтобы начать этот.",
                        "The “${other?.name ?: ""}” timer is running. Finish it to start this one.",
                    ),
                    style = T.caption, color = p.danger, textAlign = TextAlign.Center)
                Gap(12.dp)
            }
            AnimatedContent(celebrate, transitionSpec = { (fadeIn() + scaleIn(initialScale = 0.9f)) togetherWith fadeOut() }, label = "focusEnd") { done ->
                if (done) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(tr("Чудова робота! 💪", "Отличная работа! 💪", "Great work! 💪"), style = T.h2)
                        Gap(12.dp)
                        GradientButton(tr("Готово", "Готово", "Done"), Modifier.fillMaxWidth()) { nav.close() }
                    }
                } else {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly, verticalAlignment = Alignment.CenterVertically) {
                        SmallRound(enabled = timer != null, label = tr("Скинути", "Сброс", "Reset")) {
                            Store.act { Engine.cancelTimer(it) }
                        }
                        Box(
                            Modifier
                                .size(92.dp)
                                .clip(CircleShape)
                                .background(if (otherTimer != null) Brush.linearGradient(listOf(p.surface2, p.surface2)) else Brush.linearGradient(listOf(color, p.secondary)))
                                .bounceClick(enabled = otherTimer == null, scaleDown = 0.9f) {
                                    if (s.settings.haptics) haptic(false)
                                    val ms = System.currentTimeMillis()
                                    Sfx.play(if (running) Sfx.S.TAP else Sfx.S.START)
                                    Store.act { if (running) Engine.pauseTimer(it, ms) else Engine.startTimer(it, h.id, ms) }
                                },
                            contentAlignment = Alignment.Center,
                        ) {
                            if (running) PauseGlyph(Color.White, 30.dp) else PlayGlyph(Color.White, 30.dp)
                        }
                        SmallRound(enabled = timer != null && elapsed >= 60_000, label = tr("Фініш", "Финиш", "Finish"), stop = true) {
                            val ms = System.currentTimeMillis()
                            var credited = 0
                            Store.act { credited = Engine.finishTimer(it, ms, capToGoal = false) }
                            if (credited > 0) {
                                Sfx.play(Sfx.S.DONE)
                                if (s.settings.haptics) haptic(true)
                                celebrate = true
                            }
                        }
                    }
                }
            }
            Gap(18.dp)
            Text(
                if (manual) tr("Сховати", "Скрыть", "Hide")
                else tr("Займався без телефона? Додай хвилини вручну", "Занимался без телефона? Добавь минуты вручную", "Worked without your phone? Add minutes manually"),
                style = T.caption,
                color = p.primary,
                modifier = Modifier.clip(RoundedCornerShape(10.dp)).bounceClick { manual = !manual }.padding(8.dp),
            )
            if (manual) {
                var minutes by remember { mutableFloatStateOf(max(5, h.goalMinutes - doneMin.toInt()).coerceAtMost(180).toFloat()) }
                Gap(6.dp)
                Text("+" + formatMinutes(minutes.toInt()), style = T.title)
                Slider(
                    value = minutes,
                    onValueChange = { minutes = it },
                    valueRange = 5f..180f,
                    steps = 34,
                    colors = SliderDefaults.colors(thumbColor = color, activeTrackColor = color, inactiveTrackColor = color.copy(alpha = 0.2f)),
                )
                GradientButton(tr("Додати", "Добавить", "Add"), Modifier.fillMaxWidth(), height = 48.dp) {
                    Sfx.play(Sfx.S.COIN)
                    Store.act { Engine.addMinutes(it, h.id, minutes.toInt()) }
                    manual = false
                }
            }
            Gap(14.dp)
        }
    }
}

@Composable
private fun SmallRound(enabled: Boolean, label: String, stop: Boolean = false, onClick: () -> Unit) {
    val p = pal
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Box(
            Modifier
                .size(58.dp)
                .clip(CircleShape)
                .background(p.surface2)
                .graphicsLayer { alpha = if (enabled) 1f else 0.4f }
                .bounceClick(enabled = enabled, onClick = onClick),
            contentAlignment = Alignment.Center,
        ) {
            if (stop) StopGlyph(p.text, 18.dp) else Text("↺", style = T.h2, color = p.text)
        }
        Gap(6.dp)
        Text(label, style = T.caption, color = p.textDim)
    }
}
