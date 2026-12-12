@file:OptIn(ExperimentalMaterial3Api::class)

package app.iskra.ui.screens

import android.Manifest
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.Dates
import app.iskra.data.Lang
import app.iskra.data.tr
import app.iskra.data.Store
import app.iskra.data.StreakRule
import app.iskra.data.ThemeMode
import app.iskra.notify.Notifier
import app.iskra.ui.Nav
import app.iskra.ui.components.Gap
import app.iskra.ui.components.Label
import app.iskra.ui.components.Panel
import app.iskra.ui.components.TagChip
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal

@Composable
fun SettingsScreen(s: AppState, nav: Nav) {
    val p = pal
    val ctx = LocalContext.current
    var editName by remember { mutableStateOf(false) }
    var nameDraft by remember { mutableStateOf(s.name) }
    var pickEvening by remember { mutableStateOf(false) }
    var confirmReset by remember { mutableStateOf(false) }
    var notifTick by remember { mutableStateOf(0) }
    val canNotify = remember(notifTick) { Notifier.canNotify(ctx) }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { notifTick++ }

    fun update(block: (AppState) -> AppState) = Store.act { it.s = block(it.s) }

    Box(Modifier.fillMaxSize()) {
        Column(
            Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp),
        ) {
            TopBar(tr("Налаштування", "Настройки", "Settings"), onClose = { nav.close() })
            Gap(10.dp)

            Label(tr("Профіль", "Профиль", "Profile"))
            Gap(6.dp)
            Panel(radius = 22.dp, padding = 10.dp) {
                SettingRow(
                    tr("Ім’я", "Имя", "Name"),
                    s.name.ifBlank { tr("Не вказано", "Не указано", "Not set") },
                    "🙂",
                    onClick = { nameDraft = s.name; editName = true },
                )
            }

            Gap(18.dp)
            Label(tr("Мова", "Язык", "Language"))
            Gap(6.dp)
            Panel(radius = 22.dp) {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Lang.entries.forEach { l ->
                        TagChip("${l.flag}  ${l.native}", s.settings.language == l, modifier = Modifier.fillMaxWidth()) {
                            update { it.copy(settings = it.settings.copy(language = l)) }
                            Notifier.createChannels(ctx)
                        }
                    }
                }
            }

            Gap(18.dp)
            Label(tr("Оформлення", "Оформление", "Appearance"))
            Gap(6.dp)
            Panel(radius = 22.dp) {
                Text(tr("Тема", "Тема", "Theme"), style = T.title)
                Gap(8.dp)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    ThemeMode.entries.forEach { m ->
                        TagChip(m.title, s.settings.themeMode == m) { update { it.copy(settings = it.settings.copy(themeMode = m)) } }
                    }
                }
                Gap(6.dp)
                Text(tr("Кольорові теми купуються в магазині", "Цветовые темы покупаются в магазине", "Colour themes are sold in the shop"), style = T.caption, color = p.textDim)
            }

            Gap(18.dp)
            Label(tr("Стрік", "Стрик", "Streak"))
            Gap(6.dp)
            Panel(radius = 22.dp) {
                Text(tr("Коли день зараховується", "Когда день засчитывается", "When a day counts"), style = T.title)
                Gap(8.dp)
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    StreakRule.entries.forEach { r ->
                        TagChip(r.title, s.settings.streakRule == r, modifier = Modifier.fillMaxWidth()) {
                            update { it.copy(settings = it.settings.copy(streakRule = r)) }
                        }
                    }
                }
                Gap(8.dp)
                Text(
                    s.settings.streakRule.hint + tr(
                        ". Змінюється з сьогоднішнього дня; минулі дні не перераховуються.",
                        ". Меняется с сегодняшнего дня; прошлые дни не пересчитываются.",
                        ". Applies from today; past days are not recounted.",
                    ),
                    style = T.caption, color = p.textDim,
                )
            }

            Gap(18.dp)
            Label(tr("Сповіщення", "Уведомления", "Notifications"))
            Gap(6.dp)
            Panel(radius = 22.dp, padding = 10.dp) {
                if (!canNotify && Build.VERSION.SDK_INT >= 33) {
                    SettingRow(
                        tr("Дозволити сповіщення", "Разрешить уведомления", "Allow notifications"),
                        tr("Без них нагадування не прийдуть", "Без них напоминания не придут", "Reminders won't arrive without them"),
                        "🔔",
                        onClick = {
                            launcher.launch(Manifest.permission.POST_NOTIFICATIONS)
                        },
                    )
                }
                SettingRow(
                    tr("Нагадування про звички", "Напоминания о привычках", "Habit reminders"),
                    tr("Час задається в кожній звичці", "Время задаётся у каждой привычки", "Set the time in each habit"),
                    "⏰",
                ) {
                    Switch(
                        checked = s.settings.habitReminders,
                        onCheckedChange = { v -> update { it.copy(settings = it.settings.copy(habitReminders = v)) } },
                        colors = SwitchDefaults.colors(checkedTrackColor = p.primary, checkedThumbColor = Color.White),
                    )
                }
                SettingRow(
                    tr("Вечірній сигнал", "Вечерний сигнал", "Evening alert"),
                    tr("Якщо стрік під загрозою", "Если стрик под угрозой", "If your streak is at risk") + " · ${Dates.time(s.settings.eveningMinute)}",
                    "🌙",
                    onClick = { pickEvening = true },
                ) {
                    Switch(
                        checked = s.settings.eveningReminder,
                        onCheckedChange = { v -> update { it.copy(settings = it.settings.copy(eveningReminder = v)) } },
                        colors = SwitchDefaults.colors(checkedTrackColor = p.primary, checkedThumbColor = Color.White),
                    )
                }
                SettingRow(
                    tr("Звуки", "Звуки", "Sounds"),
                    tr("Виконання задач, удари по босу, нагороди", "Выполнение задач, удары по боссу, награды", "Completed tasks, boss hits, rewards"),
                    "🔊",
                ) {
                    Switch(
                        checked = s.settings.sounds,
                        onCheckedChange = { v ->
                            app.iskra.sound.Sfx.enabled = v
                            if (v) app.iskra.sound.Sfx.play(app.iskra.sound.Sfx.S.POP)
                            update { it.copy(settings = it.settings.copy(sounds = v)) }
                        },
                        colors = SwitchDefaults.colors(checkedTrackColor = p.primary, checkedThumbColor = Color.White),
                    )
                }
                SettingRow(
                    tr("Вібрація", "Вибрация", "Vibration"),
                    tr("Відгук на натискання й перемоги", "Отклик на нажатия и победы", "Feedback on taps and wins"),
                    "📳",
                ) {
                    Switch(
                        checked = s.settings.haptics,
                        onCheckedChange = { v -> update { it.copy(settings = it.settings.copy(haptics = v)) } },
                        colors = SwitchDefaults.colors(checkedTrackColor = p.primary, checkedThumbColor = Color.White),
                    )
                }
            }

            val archived = s.habits.filter { it.archived }
            if (archived.isNotEmpty()) {
                Gap(18.dp)
                Label(tr("Архів", "Архив", "Archive"))
                Gap(6.dp)
                Panel(radius = 22.dp, padding = 10.dp) {
                    archived.forEach { h ->
                        SettingRow(h.name, tr("Натисни, щоб повернути", "Нажми, чтобы вернуть", "Tap to restore"), h.emoji, onClick = {
                            Store.act { Engine.setArchived(it, h.id, false) }
                        })
                    }
                }
            }

            Gap(18.dp)
            Label(tr("Дані", "Данные", "Data"))
            Gap(6.dp)
            Panel(radius = 22.dp, padding = 10.dp) {
                SettingRow(
                    tr("Скинути весь прогрес", "Сбросить весь прогресс", "Reset all progress"),
                    tr("Звички, іскри, досягнення — усе з нуля", "Привычки, искры, достижения — всё с нуля", "Habits, sparks, achievements — all from scratch"),
                    "🗑️",
                    onClick = { confirmReset = true },
                )
            }

            Gap(24.dp)
            Text(tr("Іскра 1.2 · зроблено з 🔥", "Искра 1.2 · сделано с 🔥", "Iskra 1.2 · made with 🔥"), style = T.caption, color = p.textFaint, modifier = Modifier.fillMaxWidth())
            Gap(40.dp)
        }

        if (confirmReset) {
            ConfirmCard(
                title = tr("Скинути все?", "Сбросить всё?", "Reset everything?"),
                text = tr(
                    "Буде видалено всі звички, історію, іскри, покупки й досягнення. Це не можна скасувати.",
                    "Удалятся все привычки, история, искры, покупки и достижения. Это нельзя отменить.",
                    "All habits, history, sparks, purchases and achievements will be deleted. This can't be undone.",
                ),
                confirm = tr("Скинути", "Сбросить", "Reset"),
                danger = true,
                onConfirm = {
                    confirmReset = false
                    Store.reset()
                    nav.close()
                },
                onDismiss = { confirmReset = false },
            )
        }
    }

    if (editName) {
        AlertDialog(
            onDismissRequest = { editName = false },
            containerColor = p.surface,
            title = { Text(tr("Як тебе звати?", "Как тебя зовут?", "What's your name?"), style = T.h2) },
            text = {
                OutlinedTextField(
                    value = nameDraft,
                    onValueChange = { if (it.length <= 20) nameDraft = it },
                    singleLine = true,
                    textStyle = T.title,
                    shape = RoundedCornerShape(16.dp),
                    colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = p.primary, unfocusedBorderColor = p.outline, cursorColor = p.primary),
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    val n = nameDraft.trim()
                    update { it.copy(name = n) }
                    editName = false
                }) { Text(tr("Зберегти", "Сохранить", "Save"), style = T.title, color = p.primary) }
            },
            dismissButton = { TextButton(onClick = { editName = false }) { Text(tr("Скасувати", "Отмена", "Cancel"), style = T.title, color = p.textDim) } },
        )
    }

    if (pickEvening) {
        val st = rememberTimePickerState(s.settings.eveningMinute / 60, s.settings.eveningMinute % 60, true)
        AlertDialog(
            onDismissRequest = { pickEvening = false },
            containerColor = p.surface,
            title = { Text(tr("Вечірній сигнал", "Вечерний сигнал", "Evening alert"), style = T.h2) },
            text = {
                TimePicker(
                    state = st,
                    colors = TimePickerDefaults.colors(clockDialColor = p.surface2, selectorColor = p.primary, timeSelectorUnselectedContainerColor = p.surface2),
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    val m = st.hour * 60 + st.minute
                    update { it.copy(settings = it.settings.copy(eveningMinute = m, eveningReminder = true)) }
                    pickEvening = false
                }) { Text(tr("Готово", "Готово", "Done"), style = T.title, color = p.primary) }
            },
            dismissButton = { TextButton(onClick = { pickEvening = false }) { Text(tr("Скасувати", "Отмена", "Cancel"), style = T.title, color = p.textDim) } },
        )
    }
}
