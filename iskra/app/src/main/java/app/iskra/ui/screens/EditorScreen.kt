@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)

package app.iskra.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TimePicker
import androidx.compose.material3.TimePickerDefaults
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.AppState
import app.iskra.data.Category
import app.iskra.data.Content
import app.iskra.data.Engine
import app.iskra.data.Habit
import app.iskra.data.HabitType
import app.iskra.data.RuDate
import app.iskra.data.Store
import app.iskra.data.formatMinutes
import app.iskra.ui.Nav
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Label
import app.iskra.ui.components.Panel
import app.iskra.ui.components.TagChip
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal

/** Create or edit a habit, with a live preview card on top. */
@Composable
fun EditorScreen(s: AppState, habitId: String?, nav: Nav) {
    val p = pal
    val existing = habitId?.let { Engine.habit(s, it) }
    var name by rememberSaveable { mutableStateOf(existing?.name ?: "") }
    var emoji by rememberSaveable { mutableStateOf(existing?.emoji ?: "🔥") }
    var colorIndex by rememberSaveable { mutableIntStateOf(existing?.colorIndex ?: 0) }
    var type by rememberSaveable { mutableStateOf(existing?.type ?: HabitType.CHECK) }
    var target by rememberSaveable { mutableIntStateOf(existing?.target ?: 1) }
    var unit by rememberSaveable { mutableStateOf(existing?.unit ?: "") }
    var days by rememberSaveable { mutableIntStateOf(existing?.days ?: Habit.ALL_DAYS) }
    var category by rememberSaveable { mutableStateOf(existing?.category ?: Category.OTHER) }
    var reminder by rememberSaveable { mutableStateOf(existing?.reminderMinute) }
    var showTime by remember { mutableStateOf(false) }
    var confirmDelete by remember { mutableStateOf(false) }

    fun applyTemplate(i: Int) {
        val t = Content.templates[i]
        name = t.name; emoji = t.emoji; type = t.type; target = t.target; unit = t.unit; category = t.category; colorIndex = t.color
    }

    val color = habitColor(colorIndex)
    val canSave = name.isNotBlank() && days != 0 && (type == HabitType.CHECK || target > 0)

    Box(Modifier.fillMaxSize()) {
        Column(
            Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .imePadding(),
        ) {
            Box(Modifier.padding(horizontal = 20.dp)) {
                TopBar(if (existing == null) "Новая привычка" else "Изменить", onClose = { nav.close() })
            }
            Column(
                Modifier
                    .weight(1f)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp),
            ) {
                // live preview
                val previewTarget = if (type == HabitType.CHECK) 1 else target
                HabitCard(
                    h = Habit("preview", name.ifBlank { "Название" }, emoji, colorIndex, type, previewTarget, unit, days),
                    e = null, streak = 0, timerRunning = false, onAction = {}, onLongPress = {},
                )

                if (existing == null) {
                    Gap(18.dp)
                    Label("Быстрый старт")
                    Gap(8.dp)
                    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Content.templates.forEachIndexed { i, t ->
                            Row(
                                Modifier
                                    .clip(RoundedCornerShape(14.dp))
                                    .background(p.surface)
                                    .border(1.dp, p.outline, RoundedCornerShape(14.dp))
                                    .bounceClick { applyTemplate(i) }
                                    .padding(horizontal = 12.dp, vertical = 9.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Text(t.emoji, fontSize = 16.sp)
                                HGap(6.dp)
                                Text(t.name, style = T.label)
                            }
                        }
                    }
                }

                Gap(18.dp)
                OutlinedTextField(
                    value = name,
                    onValueChange = { if (it.length <= 32) name = it },
                    label = { Text("Название", style = T.caption) },
                    singleLine = true,
                    textStyle = T.title,
                    shape = RoundedCornerShape(18.dp),
                    keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = color, unfocusedBorderColor = p.outline, cursorColor = color,
                        focusedLabelColor = color, unfocusedLabelColor = p.textDim,
                        focusedContainerColor = p.surface, unfocusedContainerColor = p.surface,
                    ),
                    modifier = Modifier.fillMaxWidth(),
                )

                Gap(18.dp)
                Label("Иконка")
                Gap(8.dp)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Content.emojis.forEach { e ->
                        val selected = e == emoji
                        val sc by animateFloatAsState(if (selected) 1.12f else 1f, label = "emoji")
                        Box(
                            Modifier
                                .size(42.dp)
                                .graphicsLayer { scaleX = sc; scaleY = sc }
                                .clip(RoundedCornerShape(13.dp))
                                .background(if (selected) color.copy(alpha = 0.25f) else p.surface)
                                .border(if (selected) 2.dp else 0.dp, if (selected) color else Color.Transparent, RoundedCornerShape(13.dp))
                                .bounceClick { emoji = e },
                            contentAlignment = Alignment.Center,
                        ) { Text(e, fontSize = 20.sp) }
                    }
                }

                Gap(18.dp)
                Label("Цвет")
                Gap(8.dp)
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Content.habitColors.indices.forEach { i ->
                        val selected = i == colorIndex
                        val sc by animateFloatAsState(if (selected) 1.15f else 1f, label = "color")
                        Box(
                            Modifier
                                .size(28.dp)
                                .graphicsLayer { scaleX = sc; scaleY = sc }
                                .clip(CircleShape)
                                .background(habitColor(i))
                                .border(if (selected) 3.dp else 0.dp, if (selected) p.text else Color.Transparent, CircleShape)
                                .bounceClick { colorIndex = i },
                        )
                    }
                }

                Gap(20.dp)
                Label("Тип")
                Gap(8.dp)
                Row(
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(18.dp))
                        .background(p.surface)
                        .padding(4.dp),
                ) {
                    listOf(HabitType.CHECK to "✓ Отметка", HabitType.TIMER to "⏱ Таймер", HabitType.COUNT to "# Счётчик").forEach { (t, title) ->
                        val sel = t == type
                        val bg by animateColorAsState(if (sel) color else Color.Transparent, label = "type")
                        Box(
                            Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(14.dp))
                                .background(bg)
                                .bounceClick {
                                    type = t
                                    target = when (t) {
                                        HabitType.CHECK -> 1
                                        HabitType.TIMER -> if (target < 5) 30 else target
                                        HabitType.COUNT -> if (target < 2) 8 else target
                                    }
                                }
                                .padding(vertical = 11.dp),
                            contentAlignment = Alignment.Center,
                        ) { Text(title, style = T.label, color = if (sel) Color.White else p.textDim) }
                    }
                }
                Gap(6.dp)
                Text(
                    when (type) {
                        HabitType.CHECK -> "Просто отметь, когда сделано. Например: ранний подъём, дневник."
                        HabitType.TIMER -> "Встроенный таймер фокуса. Минуты копятся за день, можно частями."
                        HabitType.COUNT -> "Считай повторы: стаканы воды, отжимания, страницы."
                    },
                    style = T.caption, color = p.textDim,
                )

                AnimatedVisibility(type != HabitType.CHECK, enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut()) {
                    Column {
                        Gap(16.dp)
                        Panel(radius = 20.dp, padding = 14.dp) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Column(Modifier.weight(1f)) {
                                    Label(if (type == HabitType.TIMER) "Цель на день" else "Сколько раз")
                                    Text(if (type == HabitType.TIMER) formatMinutes(target) else "$target", style = T.h2)
                                }
                                Stepper(onMinus = {
                                    target = (target - if (type == HabitType.TIMER) 5 else 1).coerceAtLeast(1)
                                }, onPlus = {
                                    target = (target + if (type == HabitType.TIMER) 5 else 1).coerceAtMost(if (type == HabitType.TIMER) 600 else 999)
                                })
                            }
                            if (type == HabitType.TIMER) {
                                Gap(10.dp)
                                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(10, 15, 20, 25, 30, 45, 60, 90, 120).forEach { m ->
                                        TagChip(formatMinutes(m), target == m, color = color) { target = m }
                                    }
                                }
                            } else {
                                Gap(10.dp)
                                OutlinedTextField(
                                    value = unit,
                                    onValueChange = { if (it.length <= 14) unit = it },
                                    placeholder = { Text("Единица: стаканов, раз, страниц…", style = T.caption) },
                                    singleLine = true,
                                    textStyle = T.body,
                                    shape = RoundedCornerShape(14.dp),
                                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Text),
                                    colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = color, unfocusedBorderColor = p.outline, cursorColor = color),
                                    modifier = Modifier.fillMaxWidth(),
                                )
                            }
                        }
                    }
                }

                Gap(20.dp)
                Label("Дни недели")
                Gap(8.dp)
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    RuDate.weekdaysShort.forEachIndexed { i, d ->
                        val on = (days shr i) and 1 == 1
                        val bg by animateColorAsState(if (on) color else p.surface, label = "day")
                        Box(
                            Modifier
                                .size(42.dp)
                                .clip(CircleShape)
                                .background(bg)
                                .bounceClick { days = days xor (1 shl i) },
                            contentAlignment = Alignment.Center,
                        ) { Text(d, style = T.label, color = if (on) Color.White else p.textDim) }
                    }
                }
                Gap(8.dp)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    TagChip("Каждый день", days == Habit.ALL_DAYS, color = color) { days = Habit.ALL_DAYS }
                    TagChip("Будни", days == Habit.WEEKDAYS, color = color) { days = Habit.WEEKDAYS }
                    TagChip("Выходные", days == Habit.WEEKEND, color = color) { days = Habit.WEEKEND }
                }

                Gap(20.dp)
                Label("Категория")
                Gap(8.dp)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Category.entries.forEach { c ->
                        TagChip("${c.emoji} ${c.title}", c == category, color = color) { category = c }
                    }
                }

                Gap(20.dp)
                Panel(radius = 20.dp, padding = 14.dp) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text("🔔", fontSize = 20.sp)
                        HGap(12.dp)
                        Column(Modifier.weight(1f).bounceClick(enabled = reminder != null) { showTime = true }) {
                            Text("Напоминание", style = T.title)
                            Text(reminder?.let { "Каждый день в ${RuDate.time(it)} · изменить" } ?: "Выключено", style = T.caption, color = p.textDim)
                        }
                        Switch(
                            checked = reminder != null,
                            onCheckedChange = { on -> if (on) showTime = true else reminder = null },
                            colors = SwitchDefaults.colors(checkedTrackColor = color, checkedThumbColor = Color.White),
                        )
                    }
                }

                if (existing != null) {
                    Gap(20.dp)
                    Text(
                        "Удалить привычку",
                        style = T.label,
                        color = p.danger,
                        textAlign = TextAlign.Center,
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .bounceClick { confirmDelete = true }
                            .padding(12.dp),
                    )
                }
                Gap(110.dp)
            }
        }

        Box(
            Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .navigationBarsPadding()
                .imePadding()
                .padding(20.dp),
        ) {
            GradientButton(if (existing == null) "Создать" else "Сохранить", Modifier.fillMaxWidth(), enabled = canSave) {
                val h = Habit(
                    id = existing?.id ?: Store.newId(),
                    name = name.trim(), emoji = emoji, colorIndex = colorIndex, type = type,
                    target = if (type == HabitType.CHECK) 1 else target, unit = unit.trim(), days = days,
                    reminderMinute = reminder, category = category,
                    createdDay = existing?.createdDay ?: 0, archived = existing?.archived ?: false,
                )
                Store.act { Engine.saveHabit(it, h) }
                nav.close()
            }
        }

        if (showTime) {
            val st = rememberTimePickerState(initialHour = (reminder ?: 9 * 60) / 60, initialMinute = (reminder ?: 0) % 60, is24Hour = true)
            AlertDialog(
                onDismissRequest = { showTime = false },
                containerColor = p.surface,
                title = { Text("Время напоминания", style = T.h2) },
                text = {
                    TimePicker(
                        state = st,
                        colors = TimePickerDefaults.colors(
                            clockDialColor = p.surface2,
                            selectorColor = color,
                            timeSelectorSelectedContainerColor = color.copy(alpha = 0.25f),
                            timeSelectorUnselectedContainerColor = p.surface2,
                            timeSelectorSelectedContentColor = p.text,
                            timeSelectorUnselectedContentColor = p.textDim,
                        ),
                    )
                },
                confirmButton = {
                    TextButton(onClick = { reminder = st.hour * 60 + st.minute; showTime = false }) {
                        Text("Готово", style = T.title, color = color)
                    }
                },
                dismissButton = {
                    TextButton(onClick = { showTime = false }) { Text("Отмена", style = T.title, color = p.textDim) }
                },
            )
        }

        if (confirmDelete && existing != null) {
            ConfirmCard(
                title = "Удалить «${existing.name}»?",
                text = "Привычка исчезнет из списка. Заработанные искры и достижения останутся. Можно вместо этого отправить её в архив.",
                confirm = "Удалить",
                danger = true,
                onConfirm = {
                    Store.act { Engine.deleteHabit(it, existing.id) }
                    confirmDelete = false
                    nav.close()
                },
                onDismiss = { confirmDelete = false },
            )
        }
    }
}

@Composable
private fun Stepper(onMinus: () -> Unit, onPlus: () -> Unit) {
    val p = pal
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf("−" to onMinus, "+" to onPlus).forEach { (t, f) ->
            Box(
                Modifier
                    .size(44.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(p.surface2)
                    .bounceClick(onClick = f),
                contentAlignment = Alignment.Center,
            ) { Text(t, style = T.h2) }
        }
    }
}
