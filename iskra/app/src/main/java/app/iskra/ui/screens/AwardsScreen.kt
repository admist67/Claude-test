package app.iskra.ui.screens

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import app.iskra.data.Achievement
import app.iskra.data.Achievements
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.Family
import app.iskra.data.Now
import app.iskra.data.Dates
import app.iskra.data.Store
import app.iskra.data.formatNum
import app.iskra.data.tr
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Medal
import app.iskra.ui.components.Panel
import app.iskra.ui.components.ProgressLine
import app.iskra.ui.components.SectionTitle
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal

@Composable
fun AwardsScreen(s: AppState) {
    val p = pal
    val today = Now.current().day
    var openFamily by remember { mutableStateOf<Family?>(null) }
    var openSecret by remember { mutableStateOf<Achievement?>(null) }
    LaunchedEffect(s.unlocked.size) {
        if (s.unlocked.keys.any { it !in s.seenAchievements }) Store.act { Engine.markAchievementsSeen(it) }
    }
    val total = Achievements.all.size
    val got = Achievements.all.count { it.id in s.unlocked }
    val secretsGot = Achievements.secrets.count { it.id in s.unlocked }

    Box(Modifier.fillMaxSize()) {
        Page {
            Text(tr("Нагороди", "Награды", "Awards"), style = T.h1)
            Gap(4.dp)
            Text(tr("Медалі за наполегливість і секрети, про які ніхто не розповідає", "Медали за упорство и секреты, о которых никто не рассказывает", "Medals for persistence and secrets nobody talks about"), style = T.caption, color = p.textDim)
            Gap(16.dp)
            Panel(brush = Brush.linearGradient(listOf(p.primary.copy(alpha = 0.35f), p.secondary.copy(alpha = 0.18f))), radius = 26.dp) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text(tr("$got з $total", "$got из $total", "$got of $total"), style = T.h1)
                        Text(tr("досягнень відкрито", "достижений открыто", "achievements unlocked"), style = T.caption, color = p.textDim)
                    }
                    Text("🏅", style = T.display)
                }
                Gap(12.dp)
                ProgressLine(got.toFloat() / total, Modifier.fillMaxWidth(), height = 10.dp)
            }

            Gap(22.dp)
            SectionTitle(tr("Медалі", "Медали", "Medals"))
            Achievements.families.chunked(2).forEach { row ->
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    row.forEach { f -> FamilyCard(s, f, today, Modifier.weight(1f)) { openFamily = f } }
                    if (row.size == 1) Spacer(Modifier.weight(1f))
                }
                Gap(12.dp)
            }

            Gap(10.dp)
            SectionTitle(tr("Секретні", "Секретные", "Secret")) {
                Text("$secretsGot / ${Achievements.secrets.size}", style = T.label, color = p.textDim)
            }
            Text(tr("Умови приховані. Є лише натяки 🤫", "Условия скрыты. Есть только намёки 🤫", "The conditions are hidden. Only hints 🤫"), style = T.caption, color = p.textDim)
            Gap(12.dp)
            Achievements.secrets.chunked(3).forEach { row ->
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    row.forEach { a -> SecretCard(a, a.id in s.unlocked, Modifier.weight(1f)) { openSecret = a } }
                    repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
                }
                Gap(10.dp)
            }
        }

        openFamily?.let { f -> FamilyDialog(s, f, today) { openFamily = null } }
        openSecret?.let { a -> SecretDialog(s, a) { openSecret = null } }
    }
}

@Composable
private fun FamilyCard(s: AppState, f: Family, today: Long, modifier: Modifier, onClick: () -> Unit) {
    val p = pal
    val tiers = Achievements.tiered.filter { it.family == f.key }
    val reached = tiers.count { it.id in s.unlocked }
    val best = tiers.lastOrNull { it.id in s.unlocked }
    val next = tiers.firstOrNull { it.id !in s.unlocked }
    val value = Engine.metric(s, today, f.metric)
    Column(
        modifier
            .clip(RoundedCornerShape(24.dp))
            .background(p.surface)
            .border(1.dp, p.outline.copy(alpha = 0.6f), RoundedCornerShape(24.dp))
            .bounceClick(onClick = onClick)
            .padding(14.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Medal(best?.tier, f.emoji, best != null, size = 64.dp)
        Gap(10.dp)
        Text(f.title, style = T.label, textAlign = TextAlign.Center)
        Text(best?.tier?.title ?: tr("Не відкрито", "Не открыто", "Locked"), style = T.tiny, color = if (best != null) p.primary else p.textFaint)
        Gap(8.dp)
        Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            tiers.forEachIndexed { i, _ ->
                Box(
                    Modifier
                        .size(width = 16.dp, height = 5.dp)
                        .clip(RoundedCornerShape(3.dp))
                        .background(if (i < reached) p.primary else p.surface2),
                )
            }
        }
        Gap(6.dp)
        Text(
            if (next != null) "${formatNum(minOf(value, next.threshold))} / ${formatNum(next.threshold)}" else tr("Максимум!", "Максимум!", "Maxed out!"),
            style = T.tiny, color = p.textDim,
        )
    }
}

@Composable
private fun SecretCard(a: Achievement, unlocked: Boolean, modifier: Modifier, onClick: () -> Unit) {
    val p = pal
    val inf = rememberInfiniteTransition(label = "secret")
    val shimmer by inf.animateFloat(-1f, 2f, infiniteRepeatable(tween(2200, easing = LinearEasing)), label = "shimmer")
    Column(
        modifier
            .clip(RoundedCornerShape(20.dp))
            .background(
                if (unlocked) Brush.linearGradient(listOf(Color(0x33FF9EE5), Color(0x338B5CFF)))
                else Brush.linearGradient(
                    listOf(p.surface, p.surface2, p.surface),
                    start = Offset(shimmer * 400f, 0f), end = Offset(shimmer * 400f + 300f, 300f),
                ),
            )
            .border(1.dp, if (unlocked) Color(0x88B86BFF) else p.outline.copy(alpha = 0.5f), RoundedCornerShape(20.dp))
            .bounceClick(onClick = onClick)
            .padding(vertical = 14.dp, horizontal = 6.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Medal(a.tier, a.emoji, unlocked, size = 48.dp, shine = unlocked)
        Gap(8.dp)
        Text(if (unlocked) a.title else "???", style = T.tiny, textAlign = TextAlign.Center, maxLines = 2, color = if (unlocked) p.text else p.textFaint)
    }
}

@Composable
private fun FamilyDialog(s: AppState, f: Family, today: Long, onDismiss: () -> Unit) {
    val p = pal
    val value = Engine.metric(s, today, f.metric)
    DialogShell(onDismiss) {
        Text(f.emoji, style = T.display)
        Text(f.title, style = T.h2)
        Gap(14.dp)
        Achievements.tiered.filter { it.family == f.key }.forEach { a ->
            val got = a.id in s.unlocked
            Row(Modifier.fillMaxWidth().padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Medal(a.tier, f.emoji, got, size = 40.dp, shine = false)
                HGap(12.dp)
                Column(Modifier.weight(1f)) {
                    Text(a.tier.title, style = T.label, color = if (got) p.text else p.textDim)
                    Text(a.description, style = T.caption, color = p.textDim)
                    if (!got) {
                        Gap(4.dp)
                        ProgressLine(value.toFloat() / a.threshold, Modifier.fillMaxWidth(), height = 4.dp)
                    }
                }
                HGap(8.dp)
                Text(if (got) "✓" else "+${a.tier.coins} ✦", style = T.label, color = if (got) p.success else p.gold)
            }
        }
        Gap(14.dp)
        GradientButton(tr("Зрозуміло", "Понятно", "Got it"), Modifier.fillMaxWidth(), height = 48.dp) { onDismiss() }
    }
}

@Composable
private fun SecretDialog(s: AppState, a: Achievement, onDismiss: () -> Unit) {
    val p = pal
    val got = a.id in s.unlocked
    DialogShell(onDismiss) {
        Medal(a.tier, a.emoji, got, size = 90.dp)
        Gap(12.dp)
        Text(if (got) a.title else tr("Секретне досягнення", "Секретное достижение", "Secret achievement"), style = T.h2, textAlign = TextAlign.Center)
        Gap(6.dp)
        Text(if (got) a.description else tr("Натяк", "Намёк", "Hint") + ": ${a.hint}", style = T.body, color = p.textDim, textAlign = TextAlign.Center)
        if (got) {
            Gap(6.dp)
            Text(tr("Відкрито", "Открыто", "Unlocked") + " ${Dates.short(s.unlocked[a.id] ?: 0)}", style = T.caption, color = p.primary)
        } else {
            Gap(6.dp)
            Text(tr("Нагорода", "Награда", "Reward") + ": +${a.tier.coins} ✦", style = T.caption, color = p.gold)
        }
        Gap(16.dp)
        GradientButton(tr("Ок", "Ок", "OK"), Modifier.fillMaxWidth(), height = 48.dp) { onDismiss() }
    }
}
