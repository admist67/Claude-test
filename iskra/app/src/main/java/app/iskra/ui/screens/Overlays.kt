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
import app.iskra.data.Bosses
import app.iskra.data.Engine
import app.iskra.data.Levels
import app.iskra.data.Milestones
import app.iskra.data.Mood
import app.iskra.data.Now
import app.iskra.data.Shop
import app.iskra.data.Stages
import app.iskra.data.Store
import app.iskra.data.UiEvent
import app.iskra.data.formatNum
import app.iskra.data.daysText
import app.iskra.data.daysWord
import app.iskra.data.mascotName
import app.iskra.data.pf
import app.iskra.data.tr
import app.iskra.sound.Sfx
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
private fun UiEvent.isModal() = this is UiEvent.LevelUp || this is UiEvent.DayComplete || this is UiEvent.FreezesUsed ||
    this is UiEvent.StreakLost || this is UiEvent.ChestOpened || this is UiEvent.StreakMilestone ||
    this is UiEvent.BossAppeared || this is UiEvent.BossDefeated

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
        when (event) {
            is UiEvent.AchievementUnlocked, is UiEvent.ItemUnlocked -> Sfx.play(Sfx.S.ACHIEVE)
            is UiEvent.PerfectDay -> Sfx.play(Sfx.S.COIN)
            is UiEvent.Toast -> Sfx.play(Sfx.S.POP)
            else -> Unit
        }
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
                            Text(if (a.secret) tr("Секретне досягнення!", "Секретное достижение!", "Secret achievement!") else tr("Досягнення відкрито!", "Достижение открыто!", "Achievement unlocked!"), style = T.caption, color = p.primary)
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
                        Text(tr("Відкрито ексклюзив!", "Открыт эксклюзив!", "Exclusive unlocked!"), style = T.caption, color = p.primary)
                        Text(item?.name ?: "", style = T.title)
                        Text(tr("Зазирни в магазин", "Загляни в магазин", "Check out the shop"), style = T.caption, color = p.textDim)
                    }
                }
                is UiEvent.PerfectDay -> {
                    Text("💎", fontSize = 30.sp)
                    HGap(12.dp)
                    Column(Modifier.weight(1f)) {
                        Text(tr("Ідеальний день!", "Идеальный день!", "Perfect day!"), style = T.title)
                        Text(tr("Усі задачі виконано", "Все задачи выполнены", "All tasks done"), style = T.caption, color = p.textDim)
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
            is UiEvent.LevelUp -> Sfx.play(Sfx.S.LEVELUP)
            is UiEvent.DayComplete -> Sfx.play(Sfx.S.STREAK)
            is UiEvent.StreakMilestone -> Sfx.play(Sfx.S.MILESTONE)
            is UiEvent.FreezesUsed -> Sfx.play(Sfx.S.FREEZE)
            is UiEvent.StreakLost -> Sfx.play(Sfx.S.SAD)
            is UiEvent.ChestOpened -> Sfx.play(Sfx.S.CHEST)
            is UiEvent.BossAppeared -> Sfx.play(Sfx.S.BOSS_APPEAR)
            is UiEvent.BossDefeated -> Sfx.play(Sfx.S.BOSS_WIN)
            else -> Unit
        }
        when (e) {
            is UiEvent.LevelUp, is UiEvent.DayComplete -> {
                confetti.colors = listOf(p.primary, p.secondary, p.gold, Color(0xFFFF6B6B), Color.White)
                confetti.rain(150)
            }
            is UiEvent.StreakMilestone, is UiEvent.BossDefeated -> {
                confetti.colors = listOf(p.gold, Color(0xFFFFE27A), p.flame, p.primary, Color.White)
                confetti.rain(230)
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
                is UiEvent.StreakMilestone -> MilestoneCard(e, dismiss)
                is UiEvent.BossAppeared -> BossAppearedCard(e, dismiss)
                is UiEvent.BossDefeated -> BossDefeatedCard(e, dismiss)
                else -> GradientButton("OK", Modifier.fillMaxWidth()) { dismiss() }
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
    Text(tr("НОВИЙ РІВЕНЬ", "НОВЫЙ УРОВЕНЬ", "LEVEL UP"), style = T.caption, color = p.primary)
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
    Text(tr("Звання: ", "Звание: ", "Rank: ") + Levels.title(e.level), style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Text(tr("Нагорода за рівень", "Награда за уровень", "Level reward"), style = T.caption, color = p.textDim)
    Text("+${formatNum(e.coins)} ✦", style = T.h2, color = p.gold)
    Gap(20.dp)
    GradientButton(tr("Круто!", "Круто!", "Awesome!"), Modifier.fillMaxWidth()) { dismiss() }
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
        Mascot(stage.index, s.equipped.accessories, Modifier.size(150.dp), mood = Mood.HAPPY)
    }
    Text(tr("Ціль дня виконано!", "Цель дня выполнена!", "Daily goal done!"), style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Row(verticalAlignment = Alignment.Bottom) {
        Text("🔥 $shown", style = T.display, color = p.flame)
        HGap(8.dp)
        Text(daysWord(shown), style = T.title, color = p.textDim, modifier = Modifier.padding(bottom = 8.dp))
    }
    val next = Stages.next(e.streak)
    if (Stages.of(e.streak).from == e.streak && e.streak > 0) {
        Text(tr("Іскорка виросла: ", "Искорка выросла: ", "$mascotName grew: ") + "«${Stages.of(e.streak).name}»!", style = T.label, color = p.primary, textAlign = TextAlign.Center)
    } else if (next != null) {
        Text(tr("До «${next.name}» залишилося ", "До «${next.name}» осталось ", "") + daysText(next.from - e.streak) + tr("", "", " to «${next.name}»"), style = T.caption, color = p.textDim, textAlign = TextAlign.Center)
    }
    Gap(20.dp)
    GradientButton(tr("Так тримати!", "Так держать!", "Keep it up!"), Modifier.fillMaxWidth()) { dismiss() }
}

@Composable
private fun FreezeCard(e: UiEvent.FreezesUsed, dismiss: () -> Unit) {
    val p = pal
    Text("🧊", fontSize = 72.sp)
    Gap(8.dp)
    Text(tr("Заморозка врятувала стрік!", "Заморозка спасла стрик!", "A freeze saved your streak!"), style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Text(
        tr(
            "Пропуск ${e.count} ${pf(e.count, "дня|днів|днів")} прикрито заморозкою. Стрік ${daysText(e.streak)} цілий.\nЗалишилося заморозок: ${e.left}",
            "Пропуск ${e.count} ${pf(e.count, "дня|дней|дней")} прикрыт заморозкой. Стрик ${daysText(e.streak)} цел.\nОсталось заморозок: ${e.left}",
            "${e.count} missed ${pf(e.count, "day was|days were")} covered by a freeze. Your ${e.streak}-day streak is safe.\nFreezes left: ${e.left}",
        ),
        style = T.body, color = p.textDim, textAlign = TextAlign.Center,
    )
    Gap(20.dp)
    GradientButton(tr("Продовжуємо", "Продолжаем", "Let's go on"), Modifier.fillMaxWidth(), brush = Brush.horizontalGradient(listOf(p.ice, Color(0xFF3D8BFF)))) { dismiss() }
}

@Composable
private fun LostCard(e: UiEvent.StreakLost, s: AppState, dismiss: () -> Unit) {
    val p = pal
    Mascot(0, s.equipped.accessories, Modifier.size(120.dp), mood = Mood.SAD)
    Gap(6.dp)
    Text(tr("Стрік згас", "Стрик погас", "Streak lost"), style = T.h2)
    Gap(6.dp)
    Text(
        tr(
            "Серія ${daysText(e.streak)} перервалася. Буває! Головне — повернутися сьогодні.",
            "Серия ${daysText(e.streak)} прервалась. Бывает! Главное — вернуться сегодня.",
            "Your ${e.streak}-day streak ended. It happens! What matters is coming back today.",
        ),
        style = T.body, color = p.textDim, textAlign = TextAlign.Center,
    )
    Gap(20.dp)
    val today = Now.current().day
    if (e.canRestore && Engine.canRestore(s, today)) {
        GradientButton(
            tr("Повернути за", "Вернуть за", "Restore for") + " ${formatNum(e.cost)} ✦",
            Modifier.fillMaxWidth(),
            brush = Brush.horizontalGradient(listOf(Color(0xFFFF8A3D), Color(0xFFFF4D6D))),
        ) {
            if (Store.act { Engine.restoreStreak(it) }.s.lostStreak == 0) Sfx.play(Sfx.S.STREAK)
            dismiss()
        }
        Gap(10.dp)
    }
    GhostButton(tr("Почати заново", "Начать заново", "Start over"), Modifier.fillMaxWidth()) { dismiss() }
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
    Text(if (opened) tr("Скриню відкрито!", "Сундук открыт!", "Chest opened!") else tr("Відкриваємо…", "Открываем…", "Opening…"), style = T.h2)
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
    GradientButton(if (opened) tr("Забрати", "Забрать", "Collect") else "…", Modifier.fillMaxWidth(), enabled = opened) { dismiss() }
}

@Composable
private fun MilestoneCard(e: UiEvent.StreakMilestone, dismiss: () -> Unit) {
    val p = pal
    val pop = remember { Animatable(0.2f) }
    var counted by remember { mutableStateOf(0) }
    LaunchedEffect(Unit) { pop.animateTo(1f, spring(dampingRatio = Spring.DampingRatioHighBouncy, stiffness = Spring.StiffnessLow)) }
    LaunchedEffect(Unit) {
        delay(200)
        counted = e.days
    }
    val shown by animateIntAsState(counted, tween(900), label = "milestone")
    Text(tr("НАГОРОДА ЗА СТРІК", "НАГРАДА ЗА СТРИК", "STREAK REWARD"), style = T.caption, color = p.gold)
    Box(Modifier.size(196.dp), contentAlignment = Alignment.Center) {
        Rays(p.gold, Modifier.fillMaxSize())
        Box(
            Modifier
                .size(122.dp)
                .graphicsLayer { scaleX = pop.value; scaleY = pop.value; rotationZ = (1f - pop.value) * -30f }
                .clip(androidx.compose.foundation.shape.CircleShape)
                .background(Brush.linearGradient(listOf(Color(0xFFFFD25E), p.flame, Color(0xFFFF4D6D)))),
            contentAlignment = Alignment.Center,
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text("$shown", style = T.display, color = Color.White)
                Text(daysWord(e.days), style = T.caption, color = Color.White.copy(alpha = 0.85f))
            }
        }
    }
    Text(daysText(e.days) + tr(" поспіль!", " подряд!", " in a row!"), style = T.h2, textAlign = TextAlign.Center)
    Gap(6.dp)
    Text(tr("Ти тримаєш вогонь без перерви. Ось твій подарунок:", "Ты держишь огонь без перерыва. Вот твой подарок:", "You've kept the fire going non-stop. Here's your gift:"), style = T.body, color = p.textDim, textAlign = TextAlign.Center)
    Gap(14.dp)
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        RewardChip("+${formatNum(e.coins)} ✦", p.gold)
        if (e.freezes > 0) RewardChip("+${e.freezes} 🧊", p.ice)
    }
    val next = Milestones.next(e.days)
    if (next != null) {
        Gap(12.dp)
        Text(tr("Наступна нагорода — за ", "Следующая награда — за ", "Next reward: ") + daysText(next.days), style = T.caption, color = p.textFaint)
    }
    Gap(20.dp)
    GradientButton(tr("Забрати", "Забрать", "Collect"), Modifier.fillMaxWidth(), brush = Brush.horizontalGradient(listOf(Color(0xFFFFC44D), p.flame))) { dismiss() }
}

@Composable
private fun RewardChip(text: String, color: Color) {
    Box(
        Modifier
            .clip(RoundedCornerShape(16.dp))
            .background(color.copy(alpha = 0.16f))
            .border(1.dp, color.copy(alpha = 0.4f), RoundedCornerShape(16.dp))
            .padding(horizontal = 16.dp, vertical = 10.dp),
    ) { Text(text, style = T.h2, color = color) }
}

@Composable
private fun BossAppearedCard(e: UiEvent.BossAppeared, dismiss: () -> Unit) {
    val p = pal
    val boss = Bosses.of(e.index)
    val color = Color(boss.color)
    val enter = remember { Animatable(0f) }
    LaunchedEffect(Unit) { enter.animateTo(1f, spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessVeryLow)) }
    val inf = rememberInfiniteTransition(label = "bossIdle")
    val breathe by inf.animateFloat(0.94f, 1.06f, infiniteRepeatable(tween(900), androidx.compose.animation.core.RepeatMode.Reverse), label = "breathe")
    Text(tr("НОВИЙ БОС ТИЖНЯ", "НОВЫЙ БОСС НЕДЕЛИ", "NEW WEEKLY BOSS"), style = T.caption, color = color)
    Box(Modifier.size(190.dp), contentAlignment = Alignment.Center) {
        Rays(color, Modifier.fillMaxSize())
        Text(
            boss.emoji, fontSize = 92.sp,
            modifier = Modifier.graphicsLayer {
                val sc = enter.value * breathe
                scaleX = sc
                scaleY = sc
                translationY = (1f - enter.value) * 120f
            },
        )
    }
    Text(boss.name, style = T.h2, textAlign = TextAlign.Center)
    Gap(4.dp)
    Text("«${boss.taunts.first()}»", style = T.body, color = p.textDim, textAlign = TextAlign.Center)
    Gap(12.dp)
    Text(
        "❤ ${e.maxHp} " + tr(
            "здоров’я. Кожна виконана задача — удар. Переможи до неділі й отримай до ${formatNum(Engine.bossReward(e.maxHp))} ✦",
            "здоровья. Каждая выполненная задача — удар. Победи до воскресенья и получи до ${formatNum(Engine.bossReward(e.maxHp))} ✦",
            "health. Every completed task is a hit. Win before Sunday to get up to ${formatNum(Engine.bossReward(e.maxHp))} ✦",
        ),
        style = T.caption, color = p.textFaint, textAlign = TextAlign.Center,
    )
    Gap(20.dp)
    GradientButton(tr("До бою! ⚔️", "В бой! ⚔️", "Fight! ⚔️"), Modifier.fillMaxWidth(), brush = Brush.horizontalGradient(listOf(Color(0xFFFF4D6D), color))) { dismiss() }
}

@Composable
private fun BossDefeatedCard(e: UiEvent.BossDefeated, dismiss: () -> Unit) {
    val p = pal
    val boss = Bosses.of(e.index)
    val fall = remember { Animatable(0f) }
    val trophy = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        fall.animateTo(1f, tween(700))
        trophy.animateTo(1f, spring(dampingRatio = Spring.DampingRatioHighBouncy, stiffness = Spring.StiffnessLow))
    }
    Text(tr("БОСА ПЕРЕМОЖЕНО", "БОСС ПОВЕРЖЕН", "BOSS DEFEATED"), style = T.caption, color = p.gold)
    Box(Modifier.size(190.dp), contentAlignment = Alignment.Center) {
        if (trophy.value > 0f) Rays(p.gold, Modifier.fillMaxSize())
        Text(
            boss.emoji, fontSize = 84.sp,
            modifier = Modifier.graphicsLayer {
                rotationZ = fall.value * 200f
                val sc = 1f - fall.value
                scaleX = sc
                scaleY = sc
                alpha = 1f - fall.value
            },
        )
        Text("🏆", fontSize = 88.sp, modifier = Modifier.graphicsLayer { scaleX = trophy.value; scaleY = trophy.value })
    }
    Text(boss.defeat, style = T.h2, textAlign = TextAlign.Center)
    Gap(14.dp)
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        RewardChip("+${formatNum(e.coins)} ✦", p.gold)
        RewardChip("+120 XP", p.primary)
    }
    if (e.early) {
        Gap(12.dp)
        Text(tr("⚡ Бліцкриг: перемога ще до четверга!", "⚡ Блицкриг: победа ещё до четверга!", "⚡ Blitz: victory before Thursday!"), style = T.label, color = p.gold, textAlign = TextAlign.Center)
    }
    Gap(20.dp)
    GradientButton(tr("Перемога!", "Победа!", "Victory!"), Modifier.fillMaxWidth(), brush = Brush.horizontalGradient(listOf(Color(0xFFFFC44D), p.flame))) { dismiss() }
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
            GhostButton(tr("Скасувати", "Отмена", "Cancel"), Modifier.fillMaxWidth()) { onDismiss() }
        }
    }
}
