package app.iskra.ui.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.shape.CircleShape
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
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.AppState
import app.iskra.data.Bosses
import app.iskra.data.Engine
import app.iskra.data.formatNum
import app.iskra.data.daysText
import app.iskra.data.tr
import app.iskra.sound.Sfx
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Panel
import app.iskra.ui.components.ProgressLine
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Boss damage the card has already shown, kept across screens so a hit made elsewhere still animates here. */
private var seenBoss: Pair<Long, Int>? = null

@Composable
fun BossCard(s: AppState, today: Long) {
    val b = s.boss ?: return
    if (b.weekStart != Engine.weekStart(today)) return
    val p = pal
    val boss = Bosses.of(b.index)
    val color = Color(boss.color)
    val shake = remember { Animatable(0f) }
    val flash = remember { Animatable(0f) }
    val rise = remember { Animatable(1f) }
    var hitText by remember { mutableStateOf("") }
    var hitCrit by remember { mutableStateOf(false) }
    var info by remember { mutableStateOf(false) }

    LaunchedEffect(b.weekStart, b.damage) {
        val seen = seenBoss
        seenBoss = b.weekStart to b.damage
        if (seen == null || seen.first != b.weekStart || b.damage <= seen.second) return@LaunchedEffect
        val dmg = b.damage - seen.second
        delay(240)
        Sfx.play(if (b.lastCrit) Sfx.S.CRIT else Sfx.S.HIT)
        hitCrit = b.lastCrit
        hitText = if (b.lastCrit) "-$dmg " + tr("КРИТ!", "КРИТ!", "CRIT!") else "-$dmg"
        launch { rise.snapTo(0f); rise.animateTo(1f, tween(1200)) }
        launch { flash.snapTo(1f); flash.animateTo(0f, tween(500)) }
        repeat(5) { shake.animateTo(if (it % 2 == 0) 11f else -11f, tween(50)) }
        shake.animateTo(0f, tween(60))
    }

    val sleeping = b.maxHp <= 0 && !b.defeated
    val daysLeft = (b.weekStart + 6 - today + 1).toInt()
    val taunt = boss.taunts[(today % boss.taunts.size).toInt()]

    Panel(
        Modifier.bounceClick(scaleDown = 0.98f) { info = true },
        brush = Brush.linearGradient(listOf(color.copy(alpha = if (p.dark) 0.24f else 0.15f), p.surface, p.surface)),
        radius = 26.dp,
        border = color.copy(alpha = 0.35f),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(76.dp), contentAlignment = Alignment.Center) {
                Box(
                    Modifier
                        .size(66.dp)
                        .graphicsLayer {
                            rotationZ = shake.value
                            translationX = shake.value * 0.8f
                            val sc = 1f + flash.value * 0.08f
                            scaleX = sc
                            scaleY = sc
                        }
                        .clip(CircleShape)
                        .background(color.copy(alpha = 0.22f)),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        boss.emoji, fontSize = 36.sp,
                        modifier = Modifier.graphicsLayer { alpha = if (b.defeated || sleeping) 0.4f else 1f },
                    )
                    Box(Modifier.size(66.dp).background(Color(0xFFFF3B3B).copy(alpha = 0.5f * flash.value)))
                }
                if (b.defeated) Text("🏆", fontSize = 22.sp, modifier = Modifier.align(Alignment.BottomEnd))
                if (sleeping) Text("💤", fontSize = 20.sp, modifier = Modifier.align(Alignment.TopEnd))
                if (rise.value < 1f && hitText.isNotEmpty()) {
                    Text(
                        hitText,
                        style = T.title,
                        fontWeight = FontWeight.ExtraBold,
                        color = if (hitCrit) p.gold else p.danger,
                        softWrap = false,
                        modifier = Modifier
                            .align(Alignment.TopCenter)
                            .wrapContentWidth(unbounded = true)
                            .graphicsLayer {
                                translationY = -size.height * 1.6f * rise.value
                                alpha = (1f - rise.value * rise.value).coerceIn(0f, 1f)
                                val sc = if (hitCrit) 1.25f else 1f
                                scaleX = sc
                                scaleY = sc
                            },
                    )
                }
            }
            HGap(12.dp)
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(tr("БОС ТИЖНЯ", "БОСС НЕДЕЛИ", "WEEKLY BOSS"), style = T.tiny, color = color, modifier = Modifier.weight(1f))
                    Text(
                        when {
                            b.defeated -> tr("переможений", "повержен", "defeated")
                            daysLeft <= 1 -> tr("останній день!", "последний день!", "last day!")
                            else -> tr("ще ", "ещё ", "") + daysText(daysLeft) + tr("", "", " left")
                        },
                        style = T.tiny,
                        color = if (!b.defeated && daysLeft <= 1) p.danger else p.textFaint,
                    )
                }
                Text(boss.name, style = T.title)
                Text(
                    when {
                        b.defeated -> boss.defeat
                        sleeping -> tr("Дрімає: цього тижня немає задач для бою", "Дремлет: на этой неделе нет задач для боя", "Asleep: no tasks to fight with this week")
                        else -> "«$taunt»"
                    },
                    style = T.caption,
                    color = p.textDim,
                    maxLines = 2,
                )
            }
        }
        if (!sleeping) {
            Gap(12.dp)
            Row(verticalAlignment = Alignment.CenterVertically) {
                ProgressLine(
                    b.hpFraction,
                    Modifier.weight(1f),
                    brush = Brush.horizontalGradient(listOf(Color(0xFFFF4D6D), color)),
                    height = 10.dp,
                )
                HGap(10.dp)
                Text("❤ ${b.hp}/${b.maxHp}", style = T.label, color = p.textDim)
            }
            Gap(8.dp)
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    if (b.defeated) {
                        tr("Новий бос з’явиться в понеділок", "Новый босс появится в понедельник", "A new boss arrives on Monday")
                    } else {
                        tr("Кожна задача — удар. Таймери б’ють сильніше", "Каждая задача — удар. Таймеры бьют сильнее", "Every task is a hit. Timers hit harder")
                    },
                    style = T.caption, color = p.textFaint, modifier = Modifier.weight(1f),
                )
                if (!b.defeated) Text("+${formatNum(Engine.bossReward(b.maxHp))} ✦", style = T.label, color = p.gold)
            }
        }
    }

    if (info) {
        DialogShell(onDismiss = { info = false }) {
            Text(boss.emoji, fontSize = 56.sp)
            Gap(6.dp)
            Text(boss.name, style = T.h2, textAlign = TextAlign.Center)
            Gap(10.dp)
            Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(
                    tr(
                        "Щотижня приходить новий бос. Виконані задачі завдають йому шкоди:",
                        "Каждую неделю приходит новый босс. Выполненные задачи наносят ему урон:",
                        "A new boss arrives every week. Completed tasks deal damage to it:",
                    ),
                    style = T.body, color = p.textDim,
                )
                Text("⚔️  " + tr("звичайна задача — 10 шкоди", "обычная задача — 10 урона", "regular task — 10 damage"), style = T.label)
                Text("⏱  " + tr("таймер — 10 + 1 за кожні 4 хвилини цілі (до 40)", "таймер — 10 + 1 за каждые 4 минуты цели (до 40)", "timer — 10 + 1 per 4 minutes of the goal (up to 40)"), style = T.label)
                Text("💥  " + tr("15% шанс на крит — шкода ×2", "15% шанс на крит — урон ×2", "15% crit chance — damage ×2"), style = T.label)
                Text("💚  " + tr("скасування задачі лікує боса", "отмена задачи лечит босса", "undoing a task heals the boss"), style = T.label)
                Text(
                    tr(
                        "Здоров’я боса — приблизно ¾ шкоди від усіх задач тижня. Переможи до неділі: до 600 ✦ і 120 досвіду. Не встигнеш — бос утече.",
                        "Здоровье босса — примерно ¾ урона от всех задач недели. Победи до воскресенья: до 600 ✦ и 120 опыта. Не успеешь — босс сбежит.",
                        "The boss has about ¾ of the damage all of the week's tasks can deal. Win by Sunday for up to 600 ✦ and 120 XP. Too slow, and the boss escapes.",
                    ),
                    style = T.body, color = p.textDim,
                )
            }
            Spacer(Modifier.size(16.dp))
            GradientButton(tr("Зрозуміло", "Понятно", "Got it"), Modifier.fillMaxWidth(), brush = Brush.horizontalGradient(listOf(Color(0xFFFF4D6D), color))) { info = false }
        }
    }
}
