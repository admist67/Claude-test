package app.iskra.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateIntAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.Achievements
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.Levels
import app.iskra.data.Now
import app.iskra.data.Shop
import app.iskra.data.Stages
import app.iskra.data.Store
import app.iskra.data.UiEvent
import app.iskra.data.formatNum
import app.iskra.data.plural
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GhostButton
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.HGap
import app.iskra.ui.components.LocalConfetti
import app.iskra.ui.components.Mascot
import app.iskra.ui.components.Medal
import app.iskra.ui.components.rememberHaptic
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import kotlinx.coroutines.delay

private fun UiEvent.isBanner() = this is UiEvent.AchievementUnlocked || this is UiEvent.ItemUnlocked || this is UiEvent.Toast || this is UiEvent.PerfectDay
private fun UiEvent.isModal() = this is UiEvent.LevelUp || this is UiEvent.DayComplete || this is UiEvent.FreezesUsed || this is UiEvent.StreakLost || this is UiEvent.ChestOpened

/** Shows queued events: confetti right away, banners on top one by one, celebrations as modal cards. */
@Composable
fun EventsOverlay(events: List<UiEvent>, s: AppState) {
    val confetti = LocalConfetti.current
    val p = pal
    LaunchedEffect(events) {
        events.filterIsInstance<UiEvent.Confetti>().forEach {
            confetti.colors = listOf(p.primary, p.secondary, p.gold, Color(0xFFFF6B6B), Color(0xFF2ED47A), Color.White)
            confetti.rain(if (it.strong) 160 else 70)
            Store.consume(it)
        }
    }
    Box(Modifier.fillMaxSize()) {
        BannerHost(events.firstOrNull { it.isBanner() }, Modifier.align(Alignment.TopCenter))
        val modal = events.firstOrNull { it.isModal() }
        if (modal != null) {
            key(modal.id) { ModalHost(modal, s) }
        }
    }
}

@Composable
private fun BannerHost(event: UiEvent?, modifier: Modifier) {
    val p = pal
    var current by remember { mutableStateOf<UiEvent?>(null) }
    var visible by remember { mutableStateOf(false) }
    LaunchedEffect(event?.id) {
        if (event == null) return@LaunchedEffect
        current = event
        visible = true
        delay(if (event is UiEvent.AchievementUnlocked) 3200 else 2400)
        visible = false
        delay(320)
        Store.consume(event)
    }
    AnimatedVisibility(
        visible = visible,
        modifier = modifier,
        enter = slideInVertically(spring(dampingRatio = Spring.DampingRatioMediumBouncy)) { -it } + fadeIn(),
        exit = slideOutVertically(tween(260)) { -it } + fadeOut(tween(200)),
    ) {
        val e = current ?: return@AnimatedVisibility
        Row(
            Modifier
                .statusBarsPadding()
                .padding(horizontal = 16.dp, vertical = 8.dp)
                .fillMaxWidth()
                .shadow(20.dp, RoundedCornerShape(22.dp))
                .clip(RoundedCornerShape(22.dp))
                .background(p.surface)
                .border(1.dp, p.outline, RoundedCornerShape(22.dp))
                .clickable { visible = false }
                .padding(14.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            when (e) {
                is UiEvent.AchievementUnlocked -> {
                    val a = Achievements.get(e.achievementId)
                    if (a != null) {
                        Medal(a.tier, a.emoji, true, size = 48.dp)
                        HGap(12.dp)
                        Column(Modifier.weight(1f)) {
                            Text(if (a.secret) "Секретное достижение!" else "Достижение открыто!", style = T.caption, color = p.primary)
                            Text(a.title, style = T.title)
                            Text(a.description, style = T.caption, color = p.textDim)
                        }
                        Text("+${a.tier.coins} ✦", style = T.label, color = p.gold)
                    }
                }
                is UiEvent.ItemUnlocked -> {
                    val item = Shop.get(e.itemId)
                    Text(item?.emoji ?: "🎁", fontSize = 30.sp)
                    HGap(12.dp)
                    Column(Modifier.weight(1f)) {
                        Text("Открыт эксклюзив!", style = T.caption, color = p.primary)
                        Text(item?.name ?: "", style = T.title)
                        Text("Загляни в магазин", style = T.caption, color = p.textDim)
                    }
                }
                is UiEvent.PerfectDay -> {
                    Text("💎", fontSize = 30.sp)
                    HGap(12.dp)
                    Column(Modifier.weight(1f)) {
                        Text("Идеальный день!", style = T.title)
                        Text("Все задачи выполнены", style = T.caption, color = p.textDim)
                    }
                    Text("+${e.coins} ✦", style = T.label, color = p.gold)
                }
                is UiEvent.Toast -> {
                    Text(e.emoji, fontSize = 26.sp)
                    HGap(12.dp)
                    Text(e.text, style = T.label, modifier = Modifier.weight(1f))
                }
                else -> Unit
            }
        }
    }
}

@Composable
private fun ModalHost(e: UiEvent, s: AppState) {
    val p = pal
    val confetti = LocalConfetti.current
    val haptic = rememberHaptic()
    val appear = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        if (s.settings.haptics) haptic(true)
        when (e) {
            is UiEvent.LevelUp, is UiEvent.DayComplete -> {
                confetti.colors = listOf(p.primary, p.secondary, p.gold, Color(0xFFFF6B6B), Color.White)
                confetti.rain(150)
            }
            is UiEvent.ChestOpened -> if (e.jackpot) confetti.rain(220)
            else -> Unit
        }
        appear.animateTo(1f, spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessLow))
    }
    val dismiss = { Store.consume(e) }
    Box(
        Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.62f * appear.value.coerceIn(0f, 1f)))
            .clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) { },
        contentAlignment = Alignment.Center,
    ) {
        Column(
            Modifier
                .padding(28.dp)
                .graphicsLayer {
                    val sc = 0.7f + 0.3f * appear.value
                    scaleX = sc
                    scaleY = sc
                    alpha = appear.value.coerceIn(0f, 1f)
                }
                .clip(RoundedCornerShape(32.dp))
                .background(p.surface)
                .border(1.dp, p.outline, RoundedCornerShape(32.dp))
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            when (e) {
                is UiEvent.LevelUp -> LevelUpCard(e, dismiss)
                is UiEvent.DayComplete -> DayCompleteCard(e, s, dismiss)
                is UiEvent.FreezesUsed -> FreezeCard(e, dismiss)
                is UiEvent.StreakLost -> LostCard(e, s, dismiss)
                is UiEvent.ChestOpened -> ChestCard(e, dismiss)
                else -> GradientButton("Ок", Modifier.fillMaxWidth()) { dismiss() }
            }
        }
    }
}

@Composable
private fun Rays(color: Color, modifier: Modifier) {
    val inf = rememberInfiniteTransition(label = "rays")
    val rot by inf.animateFloat(0f, 360f, infiniteRepeatable(tween(12000, easing = LinearEasing)), label = "rot")
    Canvas(modifier) {
        val c = Offset(size.width / 2, size.height / 2)
        rotate(rot, c) {
            for (i in 0 until 12) {
                rotate(i * 30f, c) {
                    drawRect(
                        Brush.verticalGradient(listOf(color.copy(alpha = 0.35f), Color.Transparent), startY = 0f, endY = size.height / 2),
                        topLeft = Offset(c.x - size.width * 0.04f, 0f),
                        size = androidx.compose.ui.geometry.Size(size.width * 0.08f, size.height / 2),
                    )
                }
            }
        }
    }
}

@Composable
private fun LevelUpCard(e: UiEvent.LevelUp, dismiss: () -> Unit) {
    val p = pal
    val pop = remember { Animatable(0.3f) }
    LaunchedEffect(Unit) { pop.animateTo(1f, spring(dampingRatio = Spring.DampingRatioHighBouncy, stiffness = Spring.StiffnessLow)) }
    Text("НОВЫЙ УРОВЕНЬ", style = T.caption, color = p.primary)
    Box(Modifier.size(180.dp), contentAlignment = Alignment.Center) {
        Rays(p.secondary, Modifier.fillMaxSize())
        Box(
            Modifier
                .size(110.dp)
                .graphicsLayer { scaleX = pop.value; scaleY = pop.value }
                .clip(RoundedCornerShape(36.dp))
                .background(p.gradient),
            contentAlignment = Alignment.Center,
        ) {
            Text("${e.level}", style = T.display, color = Color.White)
        }
    }
    Text("Звание: ${Levels.title(e.level)}", style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Text("Награда за уровень", style = T.caption, color = p.textDim)
    Text("+${formatNum(e.coins)} ✦", style = T.h2, color = p.gold)
    Gap(20.dp)
    GradientButton("Круто!", Modifier.fillMaxWidth()) { dismiss() }
}

@Composable
private fun DayCompleteCard(e: UiEvent.DayComplete, s: AppState, dismiss: () -> Unit) {
    val p = pal
    var target by remember { mutableStateOf((e.streak - 1).coerceAtLeast(0)) }
    LaunchedEffect(Unit) {
        delay(350)
        target = e.streak
    }
    val shown by animateIntAsState(target, tween(700), label = "dayStreak")
    val stage = Stages.of(shown)
    Box(Modifier.size(190.dp), contentAlignment = Alignment.Center) {
        Rays(p.flame, Modifier.fillMaxSize())
        Mascot(stage.index, s.equipped.accessories, Modifier.size(150.dp))
    }
    Text("Цель дня выполнена!", style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Row(verticalAlignment = Alignment.Bottom) {
        Text("🔥 $shown", style = T.display, color = p.flame)
        HGap(8.dp)
        Text(plural(shown, "день", "дня", "дней"), style = T.title, color = p.textDim, modifier = Modifier.padding(bottom = 8.dp))
    }
    val next = Stages.next(e.streak)
    if (Stages.of(e.streak).from == e.streak && e.streak > 0) {
        Text("Искорка выросла: «${Stages.of(e.streak).name}»!", style = T.label, color = p.primary, textAlign = TextAlign.Center)
    } else if (next != null) {
        Text("До «${next.name}» осталось ${next.from - e.streak} ${plural(next.from - e.streak, "день", "дня", "дней")}", style = T.caption, color = p.textDim, textAlign = TextAlign.Center)
    }
    Gap(20.dp)
    GradientButton("Так держать!", Modifier.fillMaxWidth()) { dismiss() }
}

@Composable
private fun FreezeCard(e: UiEvent.FreezesUsed, dismiss: () -> Unit) {
    val p = pal
    Text("🧊", fontSize = 72.sp)
    Gap(8.dp)
    Text("Заморозка спасла стрик!", style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Text(
        "Пропуск ${e.count} ${plural(e.count, "дня", "дней", "дней")} прикрыт заморозкой. Стрик ${e.streak} ${plural(e.streak, "день", "дня", "дней")} цел.\nОсталось заморозок: ${e.left}",
        style = T.body, color = p.textDim, textAlign = TextAlign.Center,
    )
    Gap(20.dp)
    GradientButton("Продолжаем", Modifier.fillMaxWidth(), brush = Brush.horizontalGradient(listOf(p.ice, Color(0xFF3D8BFF)))) { dismiss() }
}

@Composable
private fun LostCard(e: UiEvent.StreakLost, s: AppState, dismiss: () -> Unit) {
    val p = pal
    Mascot(0, s.equipped.accessories, Modifier.size(120.dp))
    Gap(6.dp)
    Text("Стрик погас", style = T.h2)
    Gap(6.dp)
    Text(
        "Серия ${e.streak} ${plural(e.streak, "день", "дня", "дней")} прервалась. Бывает! Главное — вернуться сегодня.",
        style = T.body, color = p.textDim, textAlign = TextAlign.Center,
    )
    Gap(20.dp)
    val today = Now.current().day
    if (e.canRestore && Engine.canRestore(s, today)) {
        GradientButton(
            "Вернуть за ${formatNum(e.cost)} ✦",
            Modifier.fillMaxWidth(),
            brush = Brush.horizontalGradient(listOf(Color(0xFFFF8A3D), Color(0xFFFF4D6D))),
        ) {
            Store.act { Engine.restoreStreak(it) }
            dismiss()
        }
        Gap(10.dp)
    }
    GhostButton("Начать заново", Modifier.fillMaxWidth()) { dismiss() }
}

@Composable
private fun ChestCard(e: UiEvent.ChestOpened, dismiss: () -> Unit) {
    val p = pal
    var opened by remember { mutableStateOf(false) }
    val shake = remember { Animatable(0f) }
    val reveal = remember { Animatable(0f) }
    val confetti = LocalConfetti.current
    LaunchedEffect(Unit) {
        repeat(6) {
            shake.animateTo(if (it % 2 == 0) 12f else -12f, tween(70))
        }
        shake.animateTo(0f, tween(70))
        opened = true
        confetti.rain(if (e.jackpot) 200 else 60)
        reveal.animateTo(1f, spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessLow))
    }
    Text(if (opened) "Сундук открыт!" else "Открываем…", style = T.h2)
    Gap(10.dp)
    Box(Modifier.size(170.dp), contentAlignment = Alignment.Center) {
        if (opened) Rays(if (e.jackpot) p.gold else p.secondary, Modifier.fillMaxSize())
        if (!opened) {
            Text("🎁", fontSize = 90.sp, modifier = Modifier.graphicsLayer { rotationZ = shake.value })
        } else {
            Text(e.emoji, fontSize = 80.sp, color = p.gold, modifier = Modifier.graphicsLayer { scaleX = reveal.value; scaleY = reveal.value })
        }
    }
    if (opened) {
        Text(e.title, style = T.h2, color = if (e.jackpot) p.gold else p.text, textAlign = TextAlign.Center)
    }
    Gap(20.dp)
    GradientButton(if (opened) "Забрать" else "…", Modifier.fillMaxWidth(), enabled = opened) { dismiss() }
}

@Composable
fun ConfirmCard(
    title: String,
    text: String,
    confirm: String,
    danger: Boolean = false,
    onConfirm: () -> Unit,
    onDismiss: () -> Unit,
) {
    val p = pal
    Box(
        Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.6f))
            .clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) { onDismiss() },
        contentAlignment = Alignment.Center,
    ) {
        Column(
            Modifier
                .padding(28.dp)
                .clip(RoundedCornerShape(28.dp))
                .background(p.surface)
                .clickable(interactionSource = remember { MutableInteractionSource() }, indication = null) { }
                .padding(22.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(title, style = T.h2, textAlign = TextAlign.Center)
            Text(text, style = T.body, color = p.textDim, textAlign = TextAlign.Center)
            Gap(8.dp)
            GradientButton(
                confirm, Modifier.fillMaxWidth(),
                brush = if (danger) Brush.horizontalGradient(listOf(p.danger, Color(0xFFFF8A5C))) else p.gradient,
            ) { onConfirm() }
            GhostButton("Отмена", Modifier.fillMaxWidth()) { onDismiss() }
        }
    }
}
