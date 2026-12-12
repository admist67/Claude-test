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
import app.iskra.data.Dates
import app.iskra.data.Store
import app.iskra.data.formatMinutes
import app.iskra.data.formatQty
import app.iskra.data.tr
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
import kotlin.math.abs
import kotlin.math.roundToInt

/** Ready-made tap steps for a counter. */
private val StepPresets = listOf(0.1, 0.25, 0.5, 1.0, 2.0, 5.0, 10.0)

private fun isPreset(v: Double) = StepPresets.any { abs(it - v) < 1e-9 }

private fun round3(v: Double) = Math.round(v * 1000) / 1000.0

/** Create or edit a habit, with a live preview card on top. */
@Composable
fun EditorScreen(s: AppState, habitId: String?, nav: Nav) {
    val p = pal
    val existing = habitId?.let { Engine.habit(s, it) }
    var name by rememberSaveable { mutableStateOf(existing?.name ?: "") }
    var emoji by rememberSaveable { mutableStateOf(existing?.emoji ?: "🔥") }
    var colorIndex by rememberSaveable { mutableIntStateOf(existing?.colorIndex ?: 0) }
    var type by rememberSaveable { mutableStateOf(existing?.type ?: HabitType.CHECK) }
    var target by rememberSaveable { mutableStateOf(existing?.target ?: 1.0) }
    var unit by rememberSaveable { mutableStateOf(existing?.unit ?: "") }
    var step by rememberSaveable { mutableStateOf(existing?.tapStep ?: 1.0) }
    var stepText by rememberSaveable { mutableStateOf(existing?.tapStep?.takeIf { !isPreset(it) }?.let { formatQty(it) } ?: "") }
    var days by rememberSaveable { mutableIntStateOf(existing?.days ?: Habit.ALL_DAYS) }
    var category by rememberSaveable { mutableStateOf(existing?.category ?: Category.OTHER) }
    var reminder by rememberSaveable { mutableStateOf(existing?.reminderMinute) }
    var showTime by remember { mutableStateOf(false) }
    var confirmDelete by remember { mutableStateOf(false) }

    fun applyTemplate(i: Int) {
        val t = Content.templates[i]
        name = t.name; emoji = t.emoji; type = t.type; target = t.target; unit = t.unit; category = t.category; colorIndex = t.color
        step = t.step; stepText = if (isPreset(t.step)) "" else formatQty(t.step)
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
                TopBar(if (existing == null) tr("Нова звичка", "Новая привычка", "New habit") else tr("Змінити", "Изменить", "Edit"), onClose = { nav.close() })
            }
            Column(
                Modifier
                    .weight(1f)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp),
            ) {
                // live preview
                val previewTarget = if (type == HabitType.CHECK) 1.0 else target
                HabitCard(
                    h = Habit(
                        id = "preview", name = name.ifBlank { tr("Назва", "Название", "Name") }, emoji = emoji,
                        colorIndex = colorIndex, type = type, target = previewTarget, unit = unit,
                        step = if (type == HabitType.COUNT) step else 1.0, days = days,
                    ),
                    e = null, streak = 0, timerRunning = false, onAction = {}, onLongPress = {},
                )

                if (existing == null) {
                    Gap(18.dp)
                    Label(tr("Швидкий старт", "Быстрый старт", "Quick start"))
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
                    label = { Text(tr("Назва", "Название", "Name"), style = T.caption) },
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
                Label(tr("Іконка", "Иконка", "Icon"))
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
                Label(tr("Колір", "Цвет", "Color"))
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
                Label(tr("Тип", "Тип", "Type"))
                Gap(8.dp)
                Row(
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(18.dp))
                        .background(p.surface)
                        .padding(4.dp),
                ) {
                    listOf(
                        HabitType.CHECK to tr("✓ Позначка", "✓ Отметка", "✓ Check"),
                        HabitType.TIMER to tr("⏱ Таймер", "⏱ Таймер", "⏱ Timer"),
                        HabitType.COUNT to tr("# Лічильник", "# Счётчик", "# Counter"),
                    ).forEach { (t, title) ->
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
                                        HabitType.CHECK -> 1.0
                                        HabitType.TIMER -> if (target < 5) 30.0 else target.roundToInt().toDouble()
                                        HabitType.COUNT -> if (target < 2) 8.0 else target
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
                        HabitType.CHECK -> tr(
                            "Просто познач, коли зроблено. Наприклад: ранній підйом, щоденник.",
                            "Просто отметь, когда сделано. Например: ранний подъём, дневник.",
                            "Just mark it when done. For example: waking up early, journaling.",
                        )
                        HabitType.TIMER -> tr(
                            "Вбудований таймер фокусу. Хвилини накопичуються за день, можна частинами.",
                            "Встроенный таймер фокуса. Минуты копятся за день, можно частями.",
                            "A built-in focus timer. Minutes add up over the day, in parts if you like.",
                        )
                        HabitType.COUNT -> tr(
                            "Рахуй кількість: склянки води, віджимання, сторінки, кілометри.",
                            "Считай количество: стаканы воды, отжимания, страницы, километры.",
                            "Count amounts: glasses of water, push-ups, pages, kilometres.",
                        )
                    },
                    style = T.caption, color = p.textDim,
                )

                AnimatedVisibility(type != HabitType.CHECK, enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut()) {
                    Column {
                        Gap(16.dp)
                        Panel(radius = 20.dp, padding = 14.dp) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Column(Modifier.weight(1f)) {
                                    Label(if (type == HabitType.TIMER) tr("Ціль на день", "Цель на день", "Daily goal") else tr("Скільки за день", "Сколько за день", "Daily amount"))
                                    Text(
                                        if (type == HabitType.TIMER) formatMinutes(target.roundToInt())
                                        else formatQty(target) + (if (unit.isNotBlank()) " ${unit.trim()}" else ""),
                                        style = T.h2,
                                    )
                                }
                                Stepper(onMinus = {
                                    target = if (type == HabitType.TIMER) (target - 5).coerceAtLeast(1.0)
                                    else round3(target - step).coerceAtLeast(step)
                                }, onPlus = {
                                    target = if (type == HabitType.TIMER) (target + 5).coerceAtMost(600.0)
                                    else round3(target + step).coerceAtMost(99999.0)
                                })
                            }
                            if (type == HabitType.TIMER) {
                                Gap(10.dp)
                                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(10, 15, 20, 25, 30, 45, 60, 90, 120).forEach { m ->
                                        TagChip(formatMinutes(m), target == m.toDouble(), color = color) { target = m.toDouble() }
                                    }
                                }
                            } else {
                                Gap(14.dp)
                                Label(tr("Крок натискання", "Шаг нажатия", "Tap step"))
                                Gap(6.dp)
                                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    StepPresets.forEach { v ->
                                        TagChip("+" + formatQty(v), stepText.isBlank() && abs(step - v) < 1e-9, color = color) {
                                            step = v
                                            stepText = ""
                                            if (target < v) target = v
                                        }
                                    }
                                }
                                Gap(8.dp)
                                OutlinedTextField(
                                    value = stepText,
                                    onValueChange = { raw ->
                                        if (raw.length <= 7) {
                                            stepText = raw
                                            raw.trim().replace(',', '.').toDoubleOrNull()
                                                ?.takeIf { it >= 0.01 && it <= 1000.0 }
                                                ?.let { v ->
                                                    step = round3(v)
                                                    if (target < step) target = step
                                                }
                                            if (raw.isBlank() && !isPreset(step)) step = 1.0
                                        }
                                    },
                                    placeholder = { Text(tr("Свій крок, напр. 0,2", "Свой шаг, напр. 0,2", "Custom step, e.g. 0.2"), style = T.caption) },
                                    singleLine = true,
                                    textStyle = T.body,
                                    shape = RoundedCornerShape(14.dp),
                                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                                    colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = color, unfocusedBorderColor = p.outline, cursorColor = color),
                                    modifier = Modifier.fillMaxWidth(),
                                )
                                Gap(4.dp)
                                Text(
                                    tr(
                                        "Одне натискання на картці додасть +${formatQty(step)}",
                                        "Одно нажатие на карточке добавит +${formatQty(step)}",
                                        "One tap on the card adds +${formatQty(step)}",
                                    ),
                                    style = T.caption, color = p.textDim,
                                )
                                Gap(12.dp)
                                OutlinedTextField(
                                    value = unit,
                                    onValueChange = { if (it.length <= 14) unit = it },
                                    placeholder = { Text(tr("Одиниця: склянок, разів, км…", "Единица: стаканов, раз, км…", "Unit: glasses, times, km…"), style = T.caption) },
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
                Label(tr("Дні тижня", "Дни недели", "Days of the week"))
                Gap(8.dp)
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Dates.weekdaysShort.forEachIndexed { i, d ->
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
                    TagChip(tr("Щодня", "Каждый день", "Every day"), days == Habit.ALL_DAYS, color = color) { days = Habit.ALL_DAYS }
                    TagChip(tr("Будні", "Будни", "Weekdays"), days == Habit.WEEKDAYS, color = color) { days = Habit.WEEKDAYS }
                    TagChip(tr("Вихідні", "Выходные", "Weekend"), days == Habit.WEEKEND, color = color) { days = Habit.WEEKEND }
                }

                Gap(20.dp)
                Label(tr("Категорія", "Категория", "Category"))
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
                            Text(tr("Нагадування", "Напоминание", "Reminder"), style = T.title)
                            Text(
                                reminder?.let {
                                    tr("Щодня о ${Dates.time(it)} · змінити", "Каждый день в ${Dates.time(it)} · изменить", "Every day at ${Dates.time(it)} · change")
                                } ?: tr("Вимкнено", "Выключено", "Off"),
                                style = T.caption, color = p.textDim,
                            )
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
                        tr("Видалити звичку", "Удалить привычку", "Delete habit"),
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
            GradientButton(
                if (existing == null) tr("Створити", "Создать", "Create") else tr("Зберегти", "Сохранить", "Save"),
                Modifier.fillMaxWidth(), enabled = canSave,
            ) {
                val h = Habit(
                    id = existing?.id ?: Store.newId(),
                    name = name.trim(), emoji = emoji, colorIndex = colorIndex, type = type,
                    target = if (type == HabitType.CHECK) 1.0 else target, unit = unit.trim(),
                    step = if (type == HabitType.COUNT) step else 1.0, days = days,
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
                title = { Text(tr("Час нагадування", "Время напоминания", "Reminder time"), style = T.h2) },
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
                        Text(tr("Готово", "Готово", "Done"), style = T.title, color = color)
                    }
                },
                dismissButton = {
                    TextButton(onClick = { showTime = false }) { Text(tr("Скасувати", "Отмена", "Cancel"), style = T.title, color = p.textDim) }
                },
            )
        }

        if (confirmDelete && existing != null) {
            ConfirmCard(
                title = tr("Видалити «${existing.name}»?", "Удалить «${existing.name}»?", "Delete “${existing.name}”?"),
                text = tr(
                    "Звичка зникне зі списку. Зароблені іскри й досягнення залишаться. Можна натомість відправити її в архів.",
                    "Привычка исчезнет из списка. Заработанные искры и достижения останутся. Можно вместо этого отправить её в архив.",
                    "The habit will disappear from the list. Earned sparks and achievements stay. You can archive it instead.",
                ),
                confirm = tr("Видалити", "Удалить", "Delete"),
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
