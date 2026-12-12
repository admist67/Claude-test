package app.iskra.ui.screens

import android.Manifest
import android.os.Build
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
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
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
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
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.Content
import app.iskra.data.Engine
import app.iskra.data.HabitType
import app.iskra.data.Store
import app.iskra.data.formatMinutes
import app.iskra.ui.components.Bullet
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.Mascot
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal

@Composable
fun OnboardingScreen() {
    val p = pal
    var page by rememberSaveable { mutableIntStateOf(0) }
    var name by rememberSaveable { mutableStateOf("") }
    var picked by rememberSaveable { mutableStateOf(listOf(0, 4)) }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { }
    BackHandler(enabled = page > 0) { page-- }

    fun finish() {
        val templates = picked.sorted().map { Content.templates[it] }
        val ids = templates.map { Store.newId() }
        Store.act { Engine.completeOnboarding(it, name, templates, ids) }
        if (Build.VERSION.SDK_INT >= 33) launcher.launch(Manifest.permission.POST_NOTIFICATIONS)
    }

    Box(
        Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(listOf(p.primary.copy(alpha = if (p.dark) 0.22f else 0.14f), p.bg, p.bg))),
    ) {
        Column(
            Modifier
                .fillMaxSize()
                .statusBarsPadding()
                .navigationBarsPadding()
                .imePadding()
                .padding(horizontal = 24.dp),
        ) {
            Gap(16.dp)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.Center) {
                repeat(4) { i ->
                    val w by animateDpAsState(if (i == page) 26.dp else 8.dp, label = "dot")
                    val c by animateColorAsState(if (i <= page) p.primary else p.surface2, label = "dotColor")
                    Box(Modifier.padding(horizontal = 3.dp).height(8.dp).width(w).clip(RoundedCornerShape(4.dp)).background(c))
                }
            }
            AnimatedContent(
                targetState = page,
                transitionSpec = {
                    val dir = if (targetState > initialState) 1 else -1
                    (slideInHorizontally(tween(380)) { it * dir / 3 } + fadeIn(tween(380))) togetherWith
                        (slideOutHorizontally(tween(300)) { -it * dir / 3 } + fadeOut(tween(200)))
                },
                modifier = Modifier.weight(1f),
                label = "onboarding",
            ) { pg ->
                Column(
                    Modifier.fillMaxSize().verticalScroll(rememberScrollState()),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    when (pg) {
                        0 -> {
                            Spacer(Modifier.height(40.dp))
                            Mascot(2, emptyList(), Modifier.size(220.dp))
                            Gap(20.dp)
                            Text("Привет! Я Искорка", style = T.h1, textAlign = TextAlign.Center)
                            Gap(10.dp)
                            Text(
                                "Я горю, пока ты держишь ритм. Выполняй свои задачи каждый день — и я буду расти вместе с твоим стриком.",
                                style = T.body, color = p.textDim, textAlign = TextAlign.Center,
                            )
                        }
                        1 -> {
                            Spacer(Modifier.height(28.dp))
                            Text("Как это работает", style = T.h1)
                            Gap(18.dp)
                            Bullet("🔥", "Стрик", "Каждый день с выполненной целью продлевает серию. Чем она длиннее, тем больше награда")
                            Bullet("✦", "Искры", "Валюта за выполненные задачи, испытания и достижения")
                            Bullet("🧊", "Заморозки", "Спасают стрик, если пропустил день. Покупаются за искры")
                            Bullet("🏅", "Медали и секреты", "Десятки достижений. Некоторые скрыты — найди их сам")
                            Bullet("🎩", "Гардероб", "Наряжай Искорку и меняй оформление в магазине")
                        }
                        2 -> {
                            Spacer(Modifier.height(48.dp))
                            Text("👋", fontSize = 64.sp)
                            Gap(12.dp)
                            Text("Как тебя зовут?", style = T.h1, textAlign = TextAlign.Center)
                            Gap(8.dp)
                            Text("Будем обращаться по имени", style = T.body, color = p.textDim)
                            Gap(24.dp)
                            OutlinedTextField(
                                value = name,
                                onValueChange = { if (it.length <= 20) name = it },
                                placeholder = { Text("Имя", style = T.title, color = p.textFaint) },
                                singleLine = true,
                                textStyle = T.h2.copy(textAlign = TextAlign.Center),
                                shape = RoundedCornerShape(20.dp),
                                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words, imeAction = ImeAction.Done),
                                colors = OutlinedTextFieldDefaults.colors(
                                    focusedBorderColor = p.primary, unfocusedBorderColor = p.outline, cursorColor = p.primary,
                                    focusedContainerColor = p.surface, unfocusedContainerColor = p.surface,
                                ),
                                modifier = Modifier.fillMaxWidth(),
                            )
                        }
                        else -> {
                            Spacer(Modifier.height(24.dp))
                            Text("С чего начнём?", style = T.h1)
                            Gap(6.dp)
                            Text("Выбери привычки. Потом можно добавить свои", style = T.body, color = p.textDim, textAlign = TextAlign.Center)
                            Gap(18.dp)
                            Content.templates.chunked(2).forEachIndexed { rowIdx, row ->
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                    row.forEachIndexed { j, t ->
                                        val idx = rowIdx * 2 + j
                                        val sel = idx in picked
                                        val color = habitColor(t.color)
                                        val bg by animateColorAsState(if (sel) color.copy(alpha = 0.2f) else p.surface, label = "tpl")
                                        Row(
                                            Modifier
                                                .weight(1f)
                                                .clip(RoundedCornerShape(18.dp))
                                                .background(bg)
                                                .border(if (sel) 2.dp else 1.dp, if (sel) color else p.outline, RoundedCornerShape(18.dp))
                                                .bounceClick { picked = if (sel) picked - idx else picked + idx }
                                                .padding(12.dp),
                                            verticalAlignment = Alignment.CenterVertically,
                                        ) {
                                            Text(t.emoji, fontSize = 22.sp)
                                            Spacer(Modifier.width(10.dp))
                                            Column {
                                                Text(t.name, style = T.label, maxLines = 1)
                                                Text(
                                                    when (t.type) {
                                                        HabitType.TIMER -> formatMinutes(t.target)
                                                        HabitType.COUNT -> "${t.target} ${t.unit}"
                                                        HabitType.CHECK -> "отметка"
                                                    },
                                                    style = T.tiny, color = p.textDim,
                                                )
                                            }
                                        }
                                    }
                                    if (row.size == 1) Spacer(Modifier.weight(1f))
                                }
                                Gap(10.dp)
                            }
                            Gap(6.dp)
                            Text("🎁 Подарок на старт: 100 ✦ и 1 заморозка", style = T.label, color = p.gold)
                        }
                    }
                    Gap(20.dp)
                }
            }
            GradientButton(
                when (page) {
                    0 -> "Зажечь!"
                    3 -> if (picked.isEmpty()) "Начать без шаблонов" else "Начать (${picked.size})"
                    else -> "Дальше"
                },
                Modifier.fillMaxWidth(),
                enabled = page != 2 || name.isNotBlank(),
            ) {
                if (page < 3) page++ else finish()
            }
            Gap(16.dp)
        }
    }
}

