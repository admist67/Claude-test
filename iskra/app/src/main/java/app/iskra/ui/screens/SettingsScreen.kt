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
import app.iskra.data.RuDate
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
            TopBar("Настройки", onClose = { nav.close() })
            Gap(10.dp)

            Label("Профиль")
            Gap(6.dp)
            Panel(radius = 22.dp, padding = 10.dp) {
                SettingRow("Имя", s.name.ifBlank { "Не указано" }, "🙂", onClick = { nameDraft = s.name; editName = true })
            }

            Gap(18.dp)
            Label("Оформление")
            Gap(6.dp)
            Panel(radius = 22.dp) {
                Text("Тема", style = T.title)
                Gap(8.dp)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    ThemeMode.entries.forEach { m ->
                        TagChip(m.title, s.settings.themeMode == m) { update { it.copy(settings = it.settings.copy(themeMode = m)) } }
                    }
                }
                Gap(6.dp)
                Text("Цветовые темы покупаются в магазине", style = T.caption, color = p.textDim)
            }

            Gap(18.dp)
            Label("Стрик")
            Gap(6.dp)
            Panel(radius = 22.dp) {
                Text("Когда день засчитывается", style = T.title)
                Gap(8.dp)
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    StreakRule.entries.forEach { r ->
                        TagChip(r.title, s.settings.streakRule == r, modifier = Modifier.fillMaxWidth()) {
                            update { it.copy(settings = it.settings.copy(streakRule = r)) }
                        }
                    }
                }
                Gap(8.dp)
                Text(s.settings.streakRule.hint + ". Меняется с сегодняшнего дня; прошлые дни не пересчитываются.", style = T.caption, color = p.textDim)
            }

            Gap(18.dp)
            Label("Уведомления")
            Gap(6.dp)
            Panel(radius = 22.dp, padding = 10.dp) {
                if (!canNotify && Build.VERSION.SDK_INT >= 33) {
                    SettingRow("Разрешить уведомления", "Без них напоминания не придут", "🔔", onClick = {
                        launcher.launch(Manifest.permission.POST_NOTIFICATIONS)
                    })
                }
                SettingRow("Напоминания о привычках", "Время задаётся у каждой привычки", "⏰") {
                    Switch(
                        checked = s.settings.habitReminders,
                        onCheckedChange = { v -> update { it.copy(settings = it.settings.copy(habitReminders = v)) } },
                        colors = SwitchDefaults.colors(checkedTrackColor = p.primary, checkedThumbColor = Color.White),
                    )
                }
                SettingRow(
                    "Вечерний сигнал",
                    "Если стрик под угрозой · ${RuDate.time(s.settings.eveningMinute)}",
                    "🌙",
                    onClick = { pickEvening = true },
                ) {
                    Switch(
                        checked = s.settings.eveningReminder,
                        onCheckedChange = { v -> update { it.copy(settings = it.settings.copy(eveningReminder = v)) } },
                        colors = SwitchDefaults.colors(checkedTrackColor = p.primary, checkedThumbColor = Color.White),
                    )
                }
                SettingRow("Звуки", "Выполнение задач, удары по боссу, награды", "🔊") {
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
                SettingRow("Вибрация", "Отклик на нажатия и победы", "📳") {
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
                Label("Архив")
                Gap(6.dp)
                Panel(radius = 22.dp, padding = 10.dp) {
                    archived.forEach { h ->
                        SettingRow(h.name, "Нажми, чтобы вернуть", h.emoji, onClick = {
                            Store.act { Engine.setArchived(it, h.id, false) }
                        })
                    }
                }
            }

            Gap(18.dp)
            Label("Данные")
            Gap(6.dp)
            Panel(radius = 22.dp, padding = 10.dp) {
                SettingRow("Сбросить весь прогресс", "Привычки, искры, достижения — всё с нуля", "🗑️", onClick = { confirmReset = true })
            }

            Gap(24.dp)
            Text("Искра 1.0 · сделано с 🔥", style = T.caption, color = p.textFaint, modifier = Modifier.fillMaxWidth())
            Gap(40.dp)
        }

        if (confirmReset) {
            ConfirmCard(
                title = "Сбросить всё?",
                text = "Удалятся все привычки, история, искры, покупки и достижения. Это нельзя отменить.",
                confirm = "Сбросить",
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
            title = { Text("Как тебя зовут?", style = T.h2) },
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
                }) { Text("Сохранить", style = T.title, color = p.primary) }
            },
            dismissButton = { TextButton(onClick = { editName = false }) { Text("Отмена", style = T.title, color = p.textDim) } },
        )
    }

    if (pickEvening) {
        val st = rememberTimePickerState(s.settings.eveningMinute / 60, s.settings.eveningMinute % 60, true)
        AlertDialog(
            onDismissRequest = { pickEvening = false },
            containerColor = p.surface,
            title = { Text("Вечерний сигнал", style = T.h2) },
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
                }) { Text("Готово", style = T.title, color = p.primary) }
            },
            dismissButton = { TextButton(onClick = { pickEvening = false }) { Text("Отмена", style = T.title, color = p.textDim) } },
        )
    }
}
