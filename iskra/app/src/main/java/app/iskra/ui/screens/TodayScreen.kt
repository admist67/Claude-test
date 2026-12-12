package app.iskra.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.AppState
import app.iskra.data.Challenges
import app.iskra.data.Content
import app.iskra.data.DayStatus
import app.iskra.data.Engine
import app.iskra.data.HabitType
import app.iskra.data.Milestones
import app.iskra.data.Mood
import app.iskra.data.Now
import app.iskra.data.Dates
import app.iskra.data.Stages
import app.iskra.data.Store
import app.iskra.data.formatNum
import app.iskra.data.daysText
import app.iskra.data.daysWord
import app.iskra.data.mascotName
import app.iskra.data.pf
import app.iskra.data.pl
import app.iskra.data.tr
import app.iskra.sound.Sfx
import app.iskra.ui.Nav
import app.iskra.ui.Screen
import app.iskra.ui.components.EmojiBadge
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Mascot
import app.iskra.ui.components.Panel
import app.iskra.ui.components.ProgressLine
import app.iskra.ui.components.SectionTitle
import app.iskra.ui.components.StatPill
import app.iskra.ui.components.bounceClick
import app.iskra.ui.components.rememberHaptic
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import kotlinx.coroutines.delay

@Composable
fun TodayScreen(s: AppState, nav: Nav) {
    val p = pal
    val now = remember(s) { Now.current() }
    val today = now.day
    val haptic = rememberHaptic()
    val scheduled = Engine.scheduled(s, today)
    val others = Engine.activeHabits(s).filter { h -> scheduled.none { it.id == h.id } }
    var showOthers by rememberSaveable { mutableStateOf(false) }

    fun act(id: String) {
        val h = Engine.habit(s, id) ?: return
        val e = Engine.entry(s, today, id)
        if (s.settings.haptics) haptic(e?.done != true)
        when {
            e?.done == true && h.type != HabitType.CHECK -> nav.detail(id)
            h.type == HabitType.TIMER -> nav.open(Screen.Focus(id))
            h.type == HabitType.COUNT -> {
                val tx = Store.act { Engine.tapCounter(it, id) }
                val ne = Engine.entry(tx.s, today, id)
                if (ne?.done == true) Sfx.play(Sfx.S.DONE) else Sfx.play(Sfx.S.POP, 0.9f + 0.4f * ((ne?.progress ?: 0.0) / h.goal).toFloat())
            }
            else -> {
                Sfx.play(if (e?.done == true) Sfx.S.UNDO else Sfx.S.DONE)
                Store.act { Engine.toggleCheck(it, id) }
            }
        }
    }

    Box(Modifier.fillMaxSize()) {
        Page {
            Header(s, now.minute)
            Gap(16.dp)
            HeroCard(s, now)
            Gap(14.dp)
            WeekStrip(s, today)

            AnimatedVisibility(Engine.canRestore(s, today), enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut()) {
                RestoreBanner(s)
            }
            ActiveTimerPill(s, nav)

            if (s.boss?.weekStart == Engine.weekStart(today)) {
                Gap(22.dp)
                BossCard(s, today)
            }

            if (s.challengeKinds.isNotEmpty()) {
                Gap(22.dp)
                ChallengesCard(s, today)
            }

            Gap(22.dp)
            SectionTitle(tr("Задачі на сьогодні", "Задачи на сегодня", "Today's tasks")) {
                if (scheduled.isNotEmpty()) {
                    val v = Engine.dayView(s, today)
                    Text("${v.done} ${tr("з", "из", "of")} ${v.scheduled}", style = T.label, color = p.textDim)
                }
            }
            if (scheduled.isEmpty()) {
                EmptyToday(hasHabits = Engine.activeHabits(s).isNotEmpty()) { nav.open(Screen.Editor(null)) }
            }
            Column(Modifier.animateContentSize(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                scheduled.forEach { h ->
                    HabitCard(
                        h = h,
                        e = Engine.entry(s, today, h.id),
                        streak = Engine.habitStreak(s, h, today),
                        timerRunning = s.timer?.let { it.habitId == h.id && it.running } == true,
                        onAction = { act(h.id) },
                        onLongPress = { nav.detail(h.id) },
                    )
                }
            }

            if (others.isNotEmpty()) {
                Gap(18.dp)
                val rot by androidx.compose.animation.core.animateFloatAsState(if (showOthers) 180f else 0f, label = "arrow")
                Row(
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .bounceClick(scaleDown = 0.98f) { showOthers = !showOthers }
                        .padding(vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(tr("Не за розкладом сьогодні", "Не по расписанию сегодня", "Not scheduled today") + " · ${others.size}", style = T.label, color = p.textDim, modifier = Modifier.weight(1f))
                    Icon(Icons.Rounded.KeyboardArrowDown, null, tint = p.textDim, modifier = Modifier.rotate(rot))
                }
                AnimatedVisibility(showOthers, enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut()) {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        others.forEach { h ->
                            Box(Modifier.graphicsLayer { alpha = 0.75f }) {
                                HabitCard(
                                    h = h,
                                    e = Engine.entry(s, today, h.id),
                                    streak = Engine.habitStreak(s, h, today),
                                    timerRunning = s.timer?.let { it.habitId == h.id && it.running } == true,
                                    onAction = { act(h.id) },
                                    onLongPress = { nav.detail(h.id) },
                                )
                            }
                        }
                    }
                }
            }

            Gap(22.dp)
            QuoteCard(today)
        }

        // floating add button
        val inf = rememberInfiniteTransition(label = "fab")
        val glow by inf.animateFloat(0.35f, 0.7f, infiniteRepeatable(tween(1600), RepeatMode.Reverse), label = "glow")
        Box(
            Modifier
                .align(Alignment.BottomEnd)
                .navigationBarsPadding()
                .padding(end = 22.dp, bottom = 96.dp)
                .size(60.dp)
                .shadow(18.dp, CircleShape, ambientColor = p.primary.copy(alpha = glow), spotColor = p.primary.copy(alpha = glow))
                .clip(CircleShape)
                .background(p.gradient)
                .bounceClick(scaleDown = 0.88f) { nav.open(Screen.Editor(null)) },
            contentAlignment = Alignment.Center,
        ) {
            Icon(Icons.Rounded.Add, contentDescription = tr("Нова звичка", "Новая привычка", "New habit"), tint = Color.White, modifier = Modifier.size(30.dp))
        }
    }
}

@Composable
private fun Header(s: AppState, minute: Int) {
    val p = pal
    val greet = when (minute / 60) {
        in 5..11 -> tr("Доброго ранку", "Доброе утро", "Good morning")
        in 12..17 -> tr("Добрий день", "Добрый день", "Good afternoon")
        in 18..22 -> tr("Добрий вечір", "Добрый вечер", "Good evening")
        else -> tr("Доброї ночі", "Доброй ночи", "Good night")
    }
    Row(verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(Dates.long(Now.current().day).replaceFirstChar { it.uppercase() }, style = T.caption, color = p.textDim)
            Text(if (s.name.isNotBlank()) "$greet, ${s.name}" else greet, style = T.h1, maxLines = 1)
        }
        Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            StatPill("✦", s.coins, textColor = p.gold)
            StatPill("🧊", s.freezes, textColor = p.ice)
        }
    }
}

@Composable
private fun HeroCard(s: AppState, now: Now) {
    val p = pal
    val today = now.day
    val mood = Engine.mood(s, now)
    val streak = Engine.currentStreak(s, today)
    val v = Engine.dayView(s, today)
    val stage = Stages.of(streak)
    val next = Stages.next(streak)
    val haptic = rememberHaptic()
    var bubble by remember { mutableStateOf<String?>(null) }
    var bubbleKey by remember { mutableLongStateOf(0L) }
    LaunchedEffect(bubbleKey) {
        if (bubbleKey > 0) {
            delay(2200)
            bubble = null
        }
    }
    // Iskorka speaks up by herself when she is worried, sad or sleepy
    LaunchedEffect(mood) {
        val phrases = moodPhrases(mood)
        if (phrases.isNotEmpty()) {
            delay(900)
            bubble = phrases.random()
            bubbleKey++
        }
    }
    val frozenToday = today in s.manualFreezeDays && !v.goalMet
    val status = when {
        v.scheduled == 0 -> tr("Сьогодні день відпочинку. Стрік у безпеці", "Сегодня день отдыха. Стрик в безопасности", "Rest day today. Your streak is safe")
        v.goalMet -> if (v.perfect) {
            tr("Ідеальний день! Усі задачі виконано", "Идеальный день! Все задачи выполнены", "Perfect day! All tasks done")
        } else {
            tr("Стрік продовжено! Можна зробити ще більше", "Стрик продлён! Можно сделать ещё больше", "Streak extended! You can do even more")
        }
        frozenToday -> tr("Вихідний: стрік заморожено до завтра 🧊", "Выходной: стрик заморожен до завтра 🧊", "Day off: streak frozen until tomorrow 🧊")
        else -> {
            val left = v.required - v.done
            if (streak > 0) {
                tr(
                    "Виконай ще $left ${pf(left, "задачу|задачі|задач")}, щоб продовжити стрік",
                    "Выполни ещё $left ${pf(left, "задачу|задачи|задач")}, чтобы продлить стрик",
                    "Complete $left more ${pf(left, "task|tasks")} to extend your streak",
                )
            } else {
                tr(
                    "Виконай ще $left ${pf(left, "задачу|задачі|задач")}, щоб запалити стрік",
                    "Выполни ещё $left ${pf(left, "задачу|задачи|задач")}, чтобы зажечь стрик",
                    "Complete $left more ${pf(left, "task|tasks")} to light a streak",
                )
            }
        }
    }
    Panel(
        brush = Brush.linearGradient(listOf(p.primary.copy(alpha = if (p.dark) 0.30f else 0.18f), p.surface, p.surface)),
        radius = 28.dp,
        padding = 18.dp,
        border = p.outline.copy(alpha = 0.6f),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(contentAlignment = Alignment.TopCenter) {
                Mascot(
                    stage = stage.index,
                    accessories = s.equipped.accessories,
                    modifier = Modifier.size(104.dp),
                    mood = mood,
                    onTap = {
                        if (s.settings.haptics) haptic(false)
                        Sfx.play(Sfx.S.TAP, 0.85f + kotlin.random.Random.nextFloat() * 0.5f)
                        bubble = (moodPhrases(mood) + Content.mascotPhrases).random()
                        bubbleKey++
                        Store.act { Engine.tapMascot(it) }
                    },
                )
                androidx.compose.animation.AnimatedVisibility(bubble != null, enter = scaleIn() + fadeIn(), exit = scaleOut() + fadeOut()) {
                    Text(
                        bubble ?: "",
                        style = T.tiny,
                        color = p.text,
                        textAlign = TextAlign.Center,
                        modifier = Modifier
                            .widthIn(max = 112.dp)
                            .clip(RoundedCornerShape(10.dp))
                            .background(p.surface2)
                            .padding(horizontal = 8.dp, vertical = 4.dp),
                    )
                }
            }
            HGap(10.dp)
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.Bottom) {
                    val shown by androidx.compose.animation.core.animateIntAsState(streak, tween(900), label = "streak")
                    Text("$shown", style = T.display, color = if (streak > 0) p.flame else p.textDim)
                    HGap(6.dp)
                    Text(
                        daysWord(streak) + "\n" + tr("поспіль", "подряд", "in a row"),
                        style = T.caption, color = p.textDim, modifier = Modifier.padding(bottom = 6.dp),
                    )
                }
                Text(
                    stage.name + if (next != null) " · " + tr("до", "до", "to") + " «${next.name}» " + daysText(next.from - streak) else "",
                    style = T.caption,
                    color = p.textDim,
                )
                Gap(4.dp)
                val (moodText, moodColor) = moodLine(mood, p)
                Text(moodText, style = T.tiny, color = moodColor)
            }
        }
        Gap(14.dp)
        Text(status, style = T.label)
        Gap(10.dp)
        Row(verticalAlignment = Alignment.CenterVertically) {
            ProgressLine(
                if (v.required == 0) 1f else v.done.toFloat() / v.required,
                Modifier.weight(1f),
                brush = Brush.horizontalGradient(listOf(Color(0xFFFFC44D), p.flame, Color(0xFFFF4D6D))),
                height = 10.dp,
            )
            HGap(10.dp)
            Text("${minOf(v.done, v.required)}/${v.required}", style = T.label, color = p.textDim)
        }
        val milestone = Milestones.all.firstOrNull { it.days > streak }
        if (milestone != null && streak > 0) {
            val left = milestone.days - streak
            Gap(10.dp)
            Text(
                "🎁 " + tr("Нагорода за ", "Награда за ", "Reward for ") + daysText(milestone.days) + tr(" поспіль: ще ", " подряд: ещё ", " in a row: ") +
                    daysText(left) + tr("", "", " to go") +
                    " · +${formatNum(milestone.coins)} ✦" + if (milestone.freezes > 0) " + ${milestone.freezes} 🧊" else "",
                style = T.caption,
                color = p.textFaint,
            )
        }
        if (Engine.streakAtRisk(s, today) && s.freezes > 0 && v.scheduled > 0) {
            Gap(12.dp)
            Row(
                Modifier
                    .clip(RoundedCornerShape(12.dp))
                    .background(p.ice.copy(alpha = 0.12f))
                    .bounceClick {
                        Sfx.play(Sfx.S.FREEZE)
                        Store.act { Engine.takeDayOff(it) }
                    }
                    .padding(horizontal = 12.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text("🧊", fontSize = 14.sp)
                HGap(6.dp)
                Text(tr("Узяти вихідний (заморозка)", "Взять выходной (заморозка)", "Take a day off (freeze)"), style = T.caption, color = p.ice)
            }
        }
        if (s.boostDay == today) {
            Gap(10.dp)
            Text(tr("⚡ Буст ×2 діє до півночі", "⚡ Буст ×2 активен до полуночи", "⚡ Boost ×2 is on until midnight"), style = T.caption, color = p.gold)
        }
    }
}

@Composable
private fun WeekStrip(s: AppState, today: Long) {
    val p = pal
    val monday = today - Engine.dow(today)
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        for (i in 0..6) {
            val d = monday + i
            val status = Engine.dayStatus(s, d, today)
            val isToday = d == today
            val future = d > today
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(Dates.weekdaysShort[i], style = T.tiny, color = if (isToday) p.text else p.textFaint)
                Gap(6.dp)
                val (bg, mark) = when {
                    status == DayStatus.SUCCESS -> Brush.linearGradient(listOf(Color(0xFFFFB347), Color(0xFFFF5E62))) to "🔥"
                    status == DayStatus.FROZEN -> Brush.linearGradient(listOf(p.ice, Color(0xFF3D8BFF))) to "🧊"
                    status == DayStatus.REST -> Brush.linearGradient(listOf(p.surface2, p.surface2)) to "·"
                    status == DayStatus.FAIL -> Brush.linearGradient(listOf(p.surface2, p.surface2)) to "✕"
                    else -> Brush.linearGradient(listOf(p.surface, p.surface)) to ""
                }
                Box(
                    Modifier
                        .size(40.dp)
                        .clip(CircleShape)
                        .background(bg)
                        .border(
                            if (isToday) 2.dp else 1.dp,
                            if (isToday) p.primary else if (future) p.outline else Color.Transparent,
                            CircleShape,
                        ),
                    contentAlignment = Alignment.Center,
                ) {
                    if (mark.isNotEmpty()) {
                        Text(mark, fontSize = if (mark.length > 1) 16.sp else 14.sp, color = p.textFaint, textAlign = TextAlign.Center)
                    } else {
                        Text("${java.time.LocalDate.ofEpochDay(d).dayOfMonth}", style = T.label, color = if (future) p.textFaint else p.textDim)
                    }
                }
            }
        }
    }
}

@Composable
private fun RestoreBanner(s: AppState) {
    val p = pal
    val cost = Engine.restoreCost(s.lostStreak)
    Column {
        Gap(14.dp)
        Panel(color = p.danger.copy(alpha = 0.12f), border = p.danger.copy(alpha = 0.35f), radius = 22.dp) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("💔", fontSize = 28.sp)
                HGap(12.dp)
                Column(Modifier.weight(1f)) {
                    Text(tr("Стрік ${daysText(s.lostStreak)} згас", "Стрик ${daysText(s.lostStreak)} погас", "Your ${s.lostStreak}-day streak went out"), style = T.title)
                    Text(tr("Його можна повернути лише сьогодні", "Его можно вернуть только сегодня", "You can only bring it back today"), style = T.caption, color = p.textDim)
                }
            }
            Gap(12.dp)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                GradientButton(
                    tr("Повернути за", "Вернуть за", "Restore for") + " ${formatNum(cost)} ✦",
                    Modifier.weight(1f),
                    height = 46.dp,
                    brush = Brush.horizontalGradient(listOf(Color(0xFFFF8A3D), Color(0xFFFF4D6D))),
                ) {
                    if (Store.act { Engine.restoreStreak(it) }.s.lostStreak == 0) Sfx.play(Sfx.S.STREAK)
                }
                Box(
                    Modifier
                        .height(46.dp)
                        .clip(RoundedCornerShape(23.dp))
                        .background(p.surface2)
                        .bounceClick { Store.act { Engine.dismissLost(it) } }
                        .padding(horizontal = 18.dp),
                    contentAlignment = Alignment.Center,
                ) { Text(tr("Не треба", "Не надо", "No thanks"), style = T.label, color = p.textDim) }
            }
        }
    }
}

@Composable
private fun ActiveTimerPill(s: AppState, nav: Nav) {
    val p = pal
    val t = s.timer ?: return
    val h = Engine.habit(s, t.habitId) ?: return
    var nowMs by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(t) {
        while (true) {
            nowMs = System.currentTimeMillis()
            delay(1000)
        }
    }
    val sec = t.elapsedMs(nowMs) / 1000
    Gap(14.dp)
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .background(habitColor(h).copy(alpha = 0.18f))
            .bounceClick { nav.open(Screen.Focus(h.id)) }
            .padding(horizontal = 16.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text("⏱", fontSize = 20.sp)
        HGap(10.dp)
        Text("${h.name} · ${if (t.running) tr("іде", "идёт", "running") else tr("пауза", "пауза", "paused")}", style = T.label, modifier = Modifier.weight(1f))
        Text("%02d:%02d".format(sec / 60, sec % 60), style = T.title, color = habitColor(h))
    }
}

@Composable
private fun ChallengesCard(s: AppState, today: Long) {
    val p = pal
    val now = Now.current()
    val minsLeft = 24 * 60 - now.minute
    Panel(radius = 26.dp, border = p.outline.copy(alpha = 0.6f)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(tr("Випробування дня", "Испытания дня", "Daily challenges"), style = T.h2, modifier = Modifier.weight(1f))
            Text(tr("ще", "ещё", "") + " ${minsLeft / 60} ${tr("год", "ч", "h")} ${minsLeft % 60} ${tr("хв", "м", "m")}" + tr("", "", " left"), style = T.caption, color = p.textFaint)
        }
        Gap(6.dp)
        s.challengeKinds.forEachIndexed { i, kind ->
            val def = Challenges.get(kind) ?: return@forEachIndexed
            val (cur, target) = Engine.challengeProgress(s, today, kind)
            val claimed = i in s.claimedChallenges
            val complete = cur >= target
            Row(Modifier.fillMaxWidth().padding(vertical = 9.dp), verticalAlignment = Alignment.CenterVertically) {
                EmojiBadge(def.emoji, if (claimed) p.success else p.primary, size = 42.dp)
                HGap(12.dp)
                Column(Modifier.weight(1f)) {
                    Text(def.title, style = T.label)
                    Text(def.description, style = T.caption, color = p.textDim)
                    Gap(6.dp)
                    ProgressLine(cur.toFloat() / target, Modifier.fillMaxWidth(), height = 5.dp)
                }
                HGap(12.dp)
                when {
                    claimed -> Text("✓", style = T.h2, color = p.success)
                    complete -> {
                        val inf = rememberInfiniteTransition(label = "claim")
                        val sc by inf.animateFloat(1f, 1.08f, infiniteRepeatable(tween(600, easing = LinearEasing), RepeatMode.Reverse), label = "claimScale")
                        Box(
                            Modifier
                                .graphicsLayer { scaleX = sc; scaleY = sc }
                                .clip(RoundedCornerShape(14.dp))
                                .background(p.gradient)
                                .bounceClick {
                                    Sfx.play(Sfx.S.COIN)
                                    Store.act { Engine.claimChallenge(it, i) }
                                }
                                .padding(horizontal = 12.dp, vertical = 8.dp),
                        ) { Text("+${def.reward} ✦", style = T.label, color = Color.White) }
                    }
                    else -> Text("$cur/$target", style = T.label, color = p.textDim)
                }
            }
        }
    }
}

@Composable
private fun EmptyToday(hasHabits: Boolean, onAdd: () -> Unit) {
    val p = pal
    Panel(Modifier.fillMaxWidth(), radius = 26.dp) {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(if (hasHabits) "🌴" else "🌱", fontSize = 44.sp)
            Gap(8.dp)
            Text(if (hasHabits) tr("Сьогодні за планом відпочинок", "Сегодня по плану отдых", "Rest is on the plan today") else tr("Поки що немає жодної звички", "Пока нет ни одной привычки", "No habits yet"), style = T.title, textAlign = TextAlign.Center)
            Gap(4.dp)
            Text(
                if (hasHabits) {
                    tr("Можна виконати щось понад план: іскри однаково нарахуються", "Можно выполнить что-то сверх плана: искры всё равно начислятся", "You can do something extra: sparks still count")
                } else {
                    tr("Створи першу: тренування, читання, воду — що завгодно", "Создай первую: тренировку, чтение, воду — что угодно", "Create your first one: a workout, reading, water — anything")
                },
                style = T.caption, color = p.textDim, textAlign = TextAlign.Center,
            )
            if (!hasHabits) {
                Gap(14.dp)
                GradientButton(tr("Створити звичку", "Создать привычку", "Create a habit"), Modifier.fillMaxWidth(), height = 50.dp, onClick = onAdd)
            }
        }
    }
}

@Composable
private fun QuoteCard(today: Long) {
    val p = pal
    val quote = Content.quotes[(today % Content.quotes.size).toInt()]
    Panel(color = p.surface2.copy(alpha = 0.6f), radius = 22.dp) {
        Text("💭  " + tr("Думка дня", "Мысль дня", "Thought of the day"), style = T.caption, color = p.textFaint)
        Gap(6.dp)
        Text(quote, style = T.body, color = p.textDim)
    }
    Spacer(Modifier.height(8.dp))
    Spacer(Modifier.width(1.dp))
}

private fun moodPhrases(mood: Mood): List<String> = when (mood) {
    Mood.WORRIED -> listOf(
        tr("Вечір скоро… встигнемо?", "Вечер скоро… успеем?", "Evening's close… will we make it?"),
        tr("Я трохи хвилююся", "Я немного волнуюсь", "I'm a little worried"),
        tr("Давай не тягнути!", "Давай не будем тянуть!", "Let's not put it off!"),
    )
    Mood.SAD -> listOf(
        tr("Мені холодно без тебе…", "Мне холодно без тебя…", "I'm cold without you…"),
        tr("День майже скінчився 😢", "День почти кончился 😢", "The day is almost over 😢"),
        tr("Ще не пізно, правда!", "Ещё не поздно, правда!", "It's not too late, really!"),
    )
    Mood.SLEEPY -> listOf(
        tr("Ззз…", "Зззз…", "Zzz…"),
        tr("Гарно попрацювали. Спимо?", "Хорошо поработали. Спим?", "Good work today. Sleep time?"),
        tr("*позіхає*", "*зевает*", "*yawns*"),
    )
    else -> emptyList()
}

private fun moodLine(mood: Mood, p: app.iskra.ui.theme.Palette): Pair<String, Color> = when (mood) {
    Mood.HAPPY -> "😊 " + tr("Іскорка щаслива", "Искорка счастлива", "$mascotName is happy") to p.success
    Mood.CALM -> "🙂 " + tr("Іскорка спокійна", "Искорка спокойна", "$mascotName is calm") to p.textFaint
    Mood.WORRIED -> "😟 " + tr("Іскорка хвилюється", "Искорка волнуется", "$mascotName is worried") to p.gold
    Mood.SAD -> "😢 " + tr("Іскорці сумно", "Искорке грустно", "$mascotName is sad") to p.danger
    Mood.SLEEPY -> "😴 " + tr("Іскорка засинає", "Искорка засыпает", "$mascotName is falling asleep") to p.ice
}
