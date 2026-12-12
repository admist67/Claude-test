@file:OptIn(ExperimentalMaterial3Api::class)

package app.iskra.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.HabitType
import app.iskra.data.Now
import app.iskra.data.Store
import app.iskra.data.formatMinutes
import app.iskra.data.formatQty
import app.iskra.data.tr
import app.iskra.ui.Nav
import app.iskra.ui.Screen
import app.iskra.ui.components.EmojiBadge
import app.iskra.ui.components.Gap
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Heatmap
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal

/** Bottom sheet with one habit's numbers and actions. */
@Composable
fun HabitDetailSheet(s: AppState, habitId: String, nav: Nav, onDismiss: () -> Unit) {
    val p = pal
    val h = Engine.habit(s, habitId) ?: run { onDismiss(); return }
    val today = Now.current().day
    val e = Engine.entry(s, today, h.id)
    val color = habitColor(h)
    val sheet = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    var confirmArchive by remember { mutableStateOf(false) }

    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = sheet, containerColor = p.surface) {
        Column(Modifier.padding(horizontal = 20.dp).navigationBarsPadding().padding(bottom = 16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                EmojiBadge(h.emoji, color, size = 56.dp)
                HGap(14.dp)
                Column(Modifier.weight(1f)) {
                    Text(h.name, style = T.h2)
                    Text("${h.category.emoji} ${h.category.title} · ${habitSubtitle(h, e, 0)}", style = T.caption, color = p.textDim)
                }
            }
            Gap(18.dp)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MiniStat("🔥", "${Engine.habitStreak(s, h, today)}", tr("серія", "серия", "streak"), Modifier.weight(1f))
                MiniStat("🏆", "${Engine.habitBest(s, h, today)}", tr("рекорд", "рекорд", "best"), Modifier.weight(1f))
                MiniStat("✅", "${Engine.habitTotal(s, h.id)}", tr("усього", "всего", "total"), Modifier.weight(1f))
                MiniStat("📈", "${(Engine.habitRate(s, h, today) * 100).toInt()}%", tr("за 30 дн.", "за 30 дн.", "30 days"), Modifier.weight(1f))
            }
            if (h.type == HabitType.TIMER) {
                val minutes = s.logs.values.sumOf { it[h.id]?.minutes ?: 0 }
                Gap(10.dp)
                Text(tr("Усього фокусу", "Всего фокуса", "Total focus") + ": ${formatMinutes(minutes)}", style = T.label, color = p.textDim)
            }
            Gap(16.dp)
            Text(tr("Останні 12 тижнів", "Последние 12 недель", "Last 12 weeks"), style = T.caption, color = p.textDim)
            Gap(8.dp)
            val weeks = 12
            val monday = today - Engine.dow(today)
            val start = monday - (weeks - 1) * 7
            val values = (0 until weeks * 7).map { i ->
                val d = start + i
                when {
                    d > today || d < h.createdDay -> -1f
                    Engine.isDone(s, d, h.id) -> 1f
                    else -> 0f
                }
            }
            Heatmap(values, weeks)
            Gap(18.dp)

            val done = e?.done == true
            SheetAction(
                if (done) "↩️" else "✅",
                if (done) tr("Зняти позначку за сьогодні", "Снять отметку за сегодня", "Undo today's check")
                else tr("Позначити виконаним", "Отметить выполненным", "Mark as done"),
            ) {
                Store.act { Engine.toggleCheck(it, h.id) }
                onDismiss()
            }
            if (h.type == HabitType.TIMER) {
                SheetAction("⏱", tr("Відкрити таймер фокусу", "Открыть таймер фокуса", "Open focus timer")) { onDismiss(); nav.open(Screen.Focus(h.id)) }
            }
            if (h.type == HabitType.COUNT && (e?.progress ?: 0.0) > 0.0) {
                SheetAction("➖", tr("Відняти", "Убрать", "Remove") + " −" + formatQty(h.tapStep)) {
                    Store.act { Engine.increment(it, h.id, -h.tapStep) }
                }
            }
            SheetAction("✏️", tr("Змінити", "Изменить", "Edit")) { onDismiss(); nav.open(Screen.Editor(h.id)) }
            SheetAction("📦", tr("В архів", "В архив", "Archive")) { confirmArchive = true }
            if (confirmArchive) {
                Gap(6.dp)
                Box(
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(p.danger.copy(alpha = 0.12f))
                        .bounceClick {
                            Store.act { Engine.setArchived(it, h.id, true) }
                            onDismiss()
                        }
                        .padding(14.dp),
                ) {
                    Text(tr("Точно в архів? Повернути можна в налаштуваннях", "Точно в архив? Вернуть можно в настройках", "Archive it? You can bring it back in settings"), style = T.label, color = p.danger, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
                }
            }
        }
    }
}

@Composable
private fun MiniStat(emoji: String, value: String, label: String, modifier: Modifier) {
    val p = pal
    Column(
        modifier
            .clip(RoundedCornerShape(16.dp))
            .background(p.surface2)
            .padding(vertical = 10.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(emoji, style = T.label)
        Text(value, style = T.title)
        Text(label, style = T.tiny, color = p.textDim)
    }
}

@Composable
private fun SheetAction(emoji: String, title: String, onClick: () -> Unit) {
    SettingRow(title = title, emoji = emoji, onClick = onClick)
}
