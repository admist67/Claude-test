package app.iskra.ui.screens

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.AppState
import app.iskra.data.Category
import app.iskra.data.Engine
import app.iskra.data.Levels
import app.iskra.data.Now
import app.iskra.data.Dates
import app.iskra.data.Stages
import app.iskra.data.Store
import app.iskra.data.formatMinutes
import app.iskra.data.formatNum
import app.iskra.data.pf
import app.iskra.data.tr
import app.iskra.sound.Sfx
import app.iskra.ui.Nav
import app.iskra.ui.Screen
import app.iskra.ui.components.Donut
import app.iskra.ui.components.Gap
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Heatmap
import app.iskra.ui.components.Mascot
import app.iskra.ui.components.Panel
import app.iskra.ui.components.ProgressLine
import app.iskra.ui.components.RoundIconButton
import app.iskra.ui.components.SectionTitle
import app.iskra.ui.components.TagChip
import app.iskra.ui.components.WeekBars
import app.iskra.ui.components.rememberHaptic
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import kotlin.math.sin
import kotlin.random.Random

private val categoryColors = mapOf(
    Category.SPORT to Color(0xFFFF6B6B),
    Category.STUDY to Color(0xFF3D8BFF),
    Category.HEALTH to Color(0xFF2ED47A),
    Category.MIND to Color(0xFFB86BFF),
    Category.CREATIVE to Color(0xFFFFC83D),
    Category.WORK to Color(0xFF1FC7C7),
    Category.OTHER to Color(0xFF8D99AE),
)

@Composable
fun ProfileScreen(s: AppState, nav: Nav) {
    val p = pal
    val today = Now.current().day
    val streak = Engine.currentStreak(s, today)
    val stage = Stages.of(streak)
    val (level, into, need) = Levels.of(s.xp)
    val haptic = rememberHaptic()
    var showMinutes by rememberSaveable { mutableStateOf(false) }

    Page {
        // header with background, mascot and level
        Box(
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(30.dp)),
        ) {
            ProfileBackground(s.equipped.background, Modifier.matchParentSize())
            Column(Modifier.fillMaxWidth().padding(18.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.End) {
                    RoundIconButton(Icons.Rounded.Settings, background = Color.Black.copy(alpha = 0.25f), tint = Color.White) {
                        nav.open(Screen.Settings)
                    }
                }
                Mascot(
                    stage.index, s.equipped.accessories, Modifier.size(150.dp),
                    mood = Engine.mood(s, Now.current()),
                    onTap = {
                        if (s.settings.haptics) haptic(false)
                        Sfx.play(Sfx.S.TAP, 0.85f + kotlin.random.Random.nextFloat() * 0.5f)
                        Store.act { Engine.tapMascot(it) }
                    },
                )
                Gap(6.dp)
                Text(s.name.ifBlank { tr("Без імені", "Без имени", "No name") }, style = T.h1, color = Color.White, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text("${Levels.title(level)} · ${stage.name}", style = T.label, color = Color.White.copy(alpha = 0.8f))
                Gap(12.dp)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        Modifier.size(34.dp).clip(CircleShape).background(Color.White.copy(alpha = 0.22f)),
                        contentAlignment = Alignment.Center,
                    ) { Text("$level", style = T.label, color = Color.White) }
                    HGap(10.dp)
                    Column(Modifier.weight(1f)) {
                        ProgressLine(into.toFloat() / need, Modifier.fillMaxWidth(), track = Color.White.copy(alpha = 0.2f), height = 8.dp)
                        Gap(4.dp)
                        Text(tr("$into / $need XP до рівня ${level + 1}", "$into / $need XP до уровня ${level + 1}", "$into / $need XP to level ${level + 1}"), style = T.tiny, color = Color.White.copy(alpha = 0.8f))
                    }
                }
            }
        }

        Gap(18.dp)
        val stats = listOf(
            Triple("🔥", "$streak", tr("поточний стрік", "текущий стрик", "current streak")),
            Triple("🏆", "${maxOf(s.bestStreak, streak)}", tr("найкращий стрік", "лучший стрик", "best streak")),
            Triple("✅", formatNum(Engine.totalCompletions(s)), tr("виконано", "выполнено", "completed")),
            Triple("⏱️", formatMinutes(Engine.focusMinutes(s)), tr("фокусу", "фокуса", "focus")),
            Triple("💎", "${Engine.perfectDays(s, today)}", tr("ідеальних днів", "идеальных дней", "perfect days")),
            Triple("📈", "${(Engine.completionRate(s, today) * 100).toInt()}%", tr("за 30 днів", "за 30 дней", "last 30 days")),
        )
        stats.chunked(3).forEach { row ->
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                row.forEach { (e, v, l) ->
                    Column(
                        Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(20.dp))
                            .background(p.surface)
                            .padding(vertical = 14.dp, horizontal = 8.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Text(e, fontSize = 20.sp)
                        Gap(4.dp)
                        Text(v, style = T.title, maxLines = 1)
                        Text(l, style = T.tiny, color = p.textDim, maxLines = 1)
                    }
                }
            }
            Gap(10.dp)
        }

        Gap(12.dp)
        SectionTitle(tr("Активність", "Активность", "Activity"))
        Panel(radius = 24.dp) {
            val weeks = 17
            val monday = today - Engine.dow(today)
            val start = monday - (weeks - 1) * 7
            Heatmap((0 until weeks * 7).map { Engine.heat(s, start + it, today) }, weeks)
            Gap(10.dp)
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(tr("з ${Dates.short(start)}", "с ${Dates.short(start)}", "since ${Dates.short(start)}"), style = T.tiny, color = p.textFaint, modifier = Modifier.weight(1f))
                Text(tr("менше ", "меньше ", "less "), style = T.tiny, color = p.textFaint)
                listOf(0.0f, 0.3f, 0.6f, 1f).forEach { a ->
                    Box(
                        Modifier.padding(horizontal = 2.dp).size(10.dp).clip(RoundedCornerShape(3.dp))
                            .background(if (a == 0f) p.surface2 else p.primary.copy(alpha = 0.25f + 0.75f * a)),
                    )
                }
                Text(tr(" більше", " больше", " more"), style = T.tiny, color = p.textFaint)
                HGap(8.dp)
                Box(Modifier.size(10.dp).clip(RoundedCornerShape(3.dp)).background(p.ice))
                Text(tr(" заморозка", " заморозка", " freeze"), style = T.tiny, color = p.textFaint)
            }
        }

        Gap(18.dp)
        SectionTitle(tr("Тиждень", "Неделя", "Week")) {
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                TagChip(tr("Задачі", "Задачи", "Tasks"), !showMinutes) { showMinutes = false }
                TagChip(tr("Хвилини", "Минуты", "Minutes"), showMinutes) { showMinutes = true }
            }
        }
        Panel(radius = 24.dp) {
            val labels = (6 downTo 0).map { Dates.weekdaysShort[Engine.dow(today - it)] }
            WeekBars(
                if (showMinutes) Engine.weekMinutes(s, today) else Engine.weekCompletions(s, today),
                labels, highlightLast = true,
            )
        }

        val cats = Engine.categoryStats(s, today).entries.sortedByDescending { it.value }
        if (cats.isNotEmpty()) {
            Gap(18.dp)
            SectionTitle(tr("За категоріями", "По категориям", "By category"))
            Panel(radius = 24.dp) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(contentAlignment = Alignment.Center) {
                        Donut(cats.map { (categoryColors[it.key] ?: p.primary) to it.value.toFloat() }, Modifier.size(120.dp))
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("${cats.sumOf { it.value }}", style = T.h2)
                            Text(tr("за 30 дн.", "за 30 дн.", "30 days"), style = T.tiny, color = p.textDim)
                        }
                    }
                    HGap(18.dp)
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        cats.take(6).forEach { (c, n) ->
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Box(Modifier.size(10.dp).clip(CircleShape).background(categoryColors[c] ?: p.primary))
                                HGap(8.dp)
                                Text("${c.emoji} ${c.title}", style = T.caption, modifier = Modifier.weight(1f))
                                Text("$n", style = T.label, color = p.textDim)
                            }
                        }
                    }
                }
            }
        }

        val habits = Engine.activeHabits(s)
        if (habits.isNotEmpty()) {
            Gap(18.dp)
            SectionTitle(tr("Звички", "Привычки", "Habits"))
            Panel(radius = 24.dp, padding = 8.dp) {
                habits.forEach { h ->
                    val rate = Engine.habitRate(s, h, today)
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(16.dp))
                            .padding(horizontal = 8.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(h.emoji, fontSize = 22.sp)
                        HGap(12.dp)
                        Column(Modifier.weight(1f)) {
                            Text(h.name, style = T.label, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            Gap(5.dp)
                            ProgressLine(rate, Modifier.fillMaxWidth(), brush = androidx.compose.ui.graphics.SolidColor(habitColor(h)), height = 5.dp)
                        }
                        HGap(12.dp)
                        Column(horizontalAlignment = Alignment.End) {
                            Text("${(rate * 100).toInt()}%", style = T.label)
                            Text("🔥 ${Engine.habitStreak(s, h, today)}", style = T.tiny, color = p.textDim)
                        }
                    }
                }
            }
        }
        Gap(12.dp)
        Text(
            tr(
                "З Іскрою з ${Dates.short(s.installDay)} · Іскорку тицьнули ${s.mascotTaps} ${pf(s.mascotTaps, "раз|рази|разів")}",
                "С Искрой с ${Dates.short(s.installDay)} · Искорку потыкали ${s.mascotTaps} ${pf(s.mascotTaps, "раз|раза|раз")}",
                "With Iskra since ${Dates.short(s.installDay)} · Sparky was poked ${s.mascotTaps} ${pf(s.mascotTaps, "time|times")}",
            ),
            style = T.tiny, color = p.textFaint, modifier = Modifier.fillMaxWidth(),
        )
        Spacer(Modifier.height(4.dp))
    }
}

/** Twinkling stars / rising embers for the fancier profile backgrounds. */
@Composable
fun Stars(id: String, modifier: Modifier) {
    val inf = rememberInfiniteTransition(label = "stars")
    val t by inf.animateFloat(0f, 1f, infiniteRepeatable(tween(6000, easing = LinearEasing)), label = "t")
    val points = remember(id) {
        val r = Random(id.hashCode())
        List(40) { Triple(r.nextFloat(), r.nextFloat(), r.nextFloat()) }
    }
    Canvas(modifier) {
        points.forEach { (x, y, k) ->
            if (id == "bg_snow") {
                val yy = (y + t * (0.35f + k * 0.5f)) % 1f
                val xx = x * size.width + sin((t * 2f + k) * 6.28f) * (6f + k * 10f)
                drawCircle(Color.White.copy(alpha = 0.45f + 0.5f * k), radius = 1.4f + k * 3.4f, center = Offset(xx, yy * size.height))
            } else if (id == "bg_ember") {
                val yy = ((y - t * (0.4f + k * 0.6f)) % 1f + 1f) % 1f
                drawCircle(Color(0xFFFFB347).copy(alpha = 0.5f * yy), radius = 2f + k * 4f, center = Offset(x * size.width + sin((t + k) * 6.28f) * 10f, yy * size.height))
            } else {
                val a = 0.3f + 0.7f * ((sin((t * 6.28f) * (1f + k) + k * 10f) + 1f) / 2f)
                drawCircle(Color.White.copy(alpha = a * 0.9f), radius = 1.2f + k * 2.6f, center = Offset(x * size.width, y * size.height))
            }
        }
        if (id == "bg_snow") {
            // soft snowdrifts along the bottom edge
            drawOval(Color.White.copy(alpha = 0.16f), topLeft = Offset(-size.width * 0.25f, size.height * 0.86f), size = Size(size.width * 0.85f, size.height * 0.36f))
            drawOval(Color.White.copy(alpha = 0.12f), topLeft = Offset(size.width * 0.38f, size.height * 0.89f), size = Size(size.width * 0.9f, size.height * 0.34f))
        }
    }
}
