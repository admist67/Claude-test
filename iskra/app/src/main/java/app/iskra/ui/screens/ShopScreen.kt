package app.iskra.ui.screens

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.Achievements
import app.iskra.data.AppState
import app.iskra.data.Engine
import app.iskra.data.ItemKind
import app.iskra.data.Now
import app.iskra.data.Shop
import app.iskra.data.ShopItem
import app.iskra.data.Slot
import app.iskra.data.Stages
import app.iskra.data.Store
import app.iskra.data.formatNum
import app.iskra.data.mascotName
import app.iskra.data.tr
import app.iskra.sound.Sfx
import app.iskra.ui.components.Gap
import app.iskra.ui.components.GhostButton
import app.iskra.ui.components.GradientButton
import app.iskra.ui.components.HGap
import app.iskra.ui.components.Mascot
import app.iskra.ui.components.Panel
import app.iskra.ui.components.SectionTitle
import app.iskra.ui.components.StatPill
import app.iskra.ui.components.bounceClick
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal
import app.iskra.ui.theme.palette

@Composable
fun ShopScreen(s: AppState) {
    val p = pal
    val today = Now.current().day
    var selected by remember { mutableStateOf<ShopItem?>(null) }
    val stage = Stages.of(Engine.currentStreak(s, today)).index.coerceAtLeast(1)

    Box(Modifier.fillMaxSize()) {
        Page {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(tr("Магазин", "Магазин", "Shop"), style = T.h1)
                    Text(tr("Витрачай іскри на корисне й красиве", "Трать искры на полезное и красивое", "Spend sparks on useful and pretty things"), style = T.caption, color = p.textDim)
                }
                StatPill("✦", s.coins, color = p.gold.copy(alpha = 0.15f), textColor = p.gold)
            }

            Gap(18.dp)
            SectionTitle(tr("Корисне", "Полезное", "Useful"))
            Shop.consumables.forEach { item ->
                ConsumableRow(s, item, today) { selected = item }
                Gap(10.dp)
            }

            Gap(14.dp)
            SectionTitle(tr("Новорічна колекція ❄️", "Новогодняя коллекция ❄️", "Holiday collection ❄️"))
            Text(
                tr(
                    "Шапки, роги, гірлянда й сніжний фон — свято для Іскорки",
                    "Шапки, рога, гирлянда и снежный фон — праздник для Искорки",
                    "Hats, antlers, fairy lights and a snowy background for $mascotName",
                ),
                style = T.caption, color = p.textDim,
            )
            Gap(8.dp)
            ItemGrid(Shop.all.filter { it.seasonal }, s) { selected = it }

            Gap(14.dp)
            SectionTitle(tr("Гардероб", "Гардероб", "Wardrobe") + " · $mascotName")
            Panel(radius = 26.dp, brush = Brush.verticalGradient(listOf(p.primary.copy(alpha = 0.2f), p.surface))) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Mascot(stage, s.equipped.accessories, Modifier.size(110.dp), mood = Engine.mood(s, Now.current()))
                    HGap(12.dp)
                    Column(Modifier.weight(1f)) {
                        Text(tr("Вдягнено", "Надето", "Wearing"), style = T.caption, color = p.textDim)
                        Slot.entries.forEach { slot ->
                            val id = when (slot) {
                                Slot.HEAD -> s.equipped.head
                                Slot.FACE -> s.equipped.face
                                Slot.NECK -> s.equipped.neck
                            }
                            val item = id?.let { Shop.get(it) }
                            Text("${slot.title}: ${item?.let { "${it.emoji} ${it.name}" } ?: "—"}", style = T.label)
                        }
                    }
                }
            }
            Gap(12.dp)
            ItemGrid(Shop.accessories.filter { !it.seasonal }, s) { selected = it }

            Gap(14.dp)
            SectionTitle(tr("Теми оформлення", "Темы оформления", "Themes"))
            ItemGrid(Shop.themes, s) { selected = it }

            Gap(14.dp)
            SectionTitle(tr("Фон профілю", "Фон профиля", "Profile background"))
            ItemGrid(Shop.backgrounds.filter { !it.seasonal }, s) { selected = it }
        }

        selected?.let { item -> ItemDialog(s, item, stage) { selected = null } }
    }
}

@Composable
private fun ConsumableRow(s: AppState, item: ShopItem, today: Long, onClick: () -> Unit) {
    val p = pal
    val extra = when (item.id) {
        Shop.FREEZE -> tr("У запасі: ${s.freezes} з ${Shop.MAX_FREEZES}", "В запасе: ${s.freezes} из ${Shop.MAX_FREEZES}", "In stock: ${s.freezes} of ${Shop.MAX_FREEZES}")
        Shop.BOOST -> if (s.boostDay == today) tr("Активний сьогодні", "Активен сегодня", "Active today") else item.description
        else -> item.description
    }
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(22.dp))
            .background(p.surface)
            .border(1.dp, p.outline.copy(alpha = 0.6f), RoundedCornerShape(22.dp))
            .bounceClick(scaleDown = 0.97f, onClick = onClick)
            .padding(14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            Modifier.size(52.dp).clip(RoundedCornerShape(16.dp)).background(
                when (item.id) {
                    Shop.FREEZE -> p.ice.copy(alpha = 0.18f)
                    Shop.BOOST -> p.gold.copy(alpha = 0.18f)
                    else -> p.secondary.copy(alpha = 0.18f)
                },
            ),
            contentAlignment = Alignment.Center,
        ) { Text(item.emoji, fontSize = 26.sp) }
        HGap(14.dp)
        Column(Modifier.weight(1f)) {
            Text(item.name, style = T.title)
            Text(extra, style = T.caption, color = p.textDim)
        }
        HGap(8.dp)
        PriceTag(item.price, s.coins >= item.price)
    }
}

@Composable
private fun PriceTag(price: Int, affordable: Boolean) {
    val p = pal
    Box(
        Modifier
            .clip(RoundedCornerShape(12.dp))
            .background(if (affordable) p.gold.copy(alpha = 0.16f) else p.surface2)
            .padding(horizontal = 10.dp, vertical = 6.dp),
    ) {
        Text("${formatNum(price)} ✦", style = T.label, color = if (affordable) p.gold else p.textFaint)
    }
}

private fun isEquipped(s: AppState, id: String): Boolean = with(s.equipped) {
    id == head || id == face || id == neck || id == theme || id == background
}

@Composable
private fun ItemGrid(items: List<ShopItem>, s: AppState, onClick: (ShopItem) -> Unit) {
    items.chunked(3).forEach { row ->
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            row.forEach { item -> ItemCard(item, s, Modifier.weight(1f)) { onClick(item) } }
            repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
        }
        Gap(10.dp)
    }
}

@Composable
private fun ItemCard(item: ShopItem, s: AppState, modifier: Modifier, onClick: () -> Unit) {
    val p = pal
    val owned = item.id in s.owned
    val equipped = isEquipped(s, item.id)
    val locked = item.requires != null && !owned
    Column(
        modifier
            .clip(RoundedCornerShape(20.dp))
            .background(if (equipped) p.primary.copy(alpha = 0.16f) else p.surface)
            .border(if (equipped) 2.dp else 1.dp, if (equipped) p.primary else p.outline.copy(alpha = 0.6f), RoundedCornerShape(20.dp))
            .bounceClick(onClick = onClick)
            .padding(vertical = 12.dp, horizontal = 6.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        if (item.kind == ItemKind.THEME) {
            val tp = palette(true, item.id)
            Box(Modifier.size(38.dp).clip(CircleShape).background(Brush.linearGradient(listOf(tp.primary, tp.secondary))))
        } else {
            Text(item.emoji, fontSize = 30.sp)
        }
        Gap(6.dp)
        Text(item.name, style = T.tiny, textAlign = TextAlign.Center, maxLines = 2, modifier = Modifier.height(26.dp))
        Gap(4.dp)
        when {
            equipped -> Text(tr("Вдягнено", "Надето", "On"), style = T.tiny, color = p.primary)
            owned -> Text(tr("Є", "Есть", "Owned"), style = T.tiny, color = p.success)
            locked -> Text(tr("🔒 Ексклюзив", "🔒 Эксклюзив", "🔒 Exclusive"), style = T.tiny, color = p.textFaint)
            else -> Text("${formatNum(item.price)} ✦", style = T.tiny, color = if (s.coins >= item.price) p.gold else p.textFaint)
        }
    }
}

@Composable
private fun ItemDialog(s: AppState, item: ShopItem, stage: Int, onDismiss: () -> Unit) {
    val p = pal
    val owned = item.id in s.owned
    val equipped = isEquipped(s, item.id)
    DialogShell(onDismiss) {
        when (item.kind) {
            ItemKind.ACCESSORY -> {
                val preview = s.equipped.accessories.filter { id -> Shop.get(id)?.slot != item.slot } + item.id
                Mascot(stage, preview, Modifier.size(150.dp), mood = app.iskra.data.Mood.HAPPY)
            }
            ItemKind.THEME -> {
                val tp = palette(p.dark, item.id)
                Box(Modifier.size(110.dp).clip(RoundedCornerShape(32.dp)).background(Brush.linearGradient(listOf(tp.primary, tp.secondary))))
                Gap(10.dp)
            }
            ItemKind.BACKGROUND -> {
                ProfileBackground(item.id, Modifier.fillMaxWidth().height(110.dp).clip(RoundedCornerShape(22.dp)))
                Gap(10.dp)
            }
            ItemKind.CONSUMABLE -> Text(item.emoji, fontSize = 72.sp)
        }
        Gap(6.dp)
        Text(item.name, style = T.h2, textAlign = TextAlign.Center)
        if (item.description.isNotEmpty()) {
            Gap(4.dp)
            Text(item.description, style = T.body, color = p.textDim, textAlign = TextAlign.Center)
        }
        if (item.slot != null) Text(tr("Слот", "Слот", "Slot") + ": ${item.slot.title}", style = T.caption, color = p.textFaint)
        Gap(18.dp)
        when {
            item.kind == ItemKind.CONSUMABLE -> {
                GradientButton(tr("Купити за", "Купить за", "Buy for") + " ${formatNum(item.price)} ✦", Modifier.fillMaxWidth(), enabled = s.coins >= item.price) {
                    if (Store.act { Engine.buy(it, item.id) }.s.coins < s.coins) Sfx.play(Sfx.S.COIN)
                    onDismiss()
                }
            }
            owned && item.kind == ItemKind.ACCESSORY -> {
                GradientButton(if (equipped) tr("Зняти", "Снять", "Take off") else tr("Вдягнути", "Надеть", "Put on"), Modifier.fillMaxWidth()) {
                    Sfx.play(Sfx.S.POP)
                    Store.act { Engine.equip(it, item.id) }
                    onDismiss()
                }
            }
            owned -> {
                GradientButton(if (equipped) tr("Вже застосовано", "Уже применено", "Already applied") else tr("Застосувати", "Применить", "Apply"), Modifier.fillMaxWidth(), enabled = !equipped) {
                    Sfx.play(Sfx.S.POP)
                    Store.act { Engine.equip(it, item.id) }
                    onDismiss()
                }
            }
            item.requires != null -> {
                val a = Achievements.get(item.requires)
                Panel(color = p.surface2, radius = 18.dp, padding = 14.dp) {
                    Text(tr("🔒 Ексклюзив. Купити не можна", "🔒 Эксклюзив. Нельзя купить", "🔒 Exclusive. Can't be bought"), style = T.label)
                    Text(
                        tr(
                            "Відкриється за досягнення «${a?.title}»: ${a?.description}",
                            "Откроется за достижение «${a?.title}»: ${a?.description}",
                            "Unlocks with the achievement “${a?.title}”: ${a?.description}",
                        ),
                        style = T.caption, color = p.textDim,
                    )
                }
            }
            else -> {
                GradientButton(tr("Купити за", "Купить за", "Buy for") + " ${formatNum(item.price)} ✦", Modifier.fillMaxWidth(), enabled = s.coins >= item.price) {
                    if (Store.act { Engine.buy(it, item.id) }.s.coins < s.coins) Sfx.play(Sfx.S.COIN)
                    onDismiss()
                }
                if (s.coins < item.price) {
                    Gap(6.dp)
                    Text(tr("Не вистачає", "Не хватает", "You need") + " ${formatNum(item.price - s.coins)} ✦" + tr("", "", " more"), style = T.caption, color = p.textDim)
                }
            }
        }
        Gap(8.dp)
        GhostButton(tr("Закрити", "Закрыть", "Close"), Modifier.fillMaxWidth(), height = 46.dp) { onDismiss() }
    }
}

/** The decorative header behind the mascot on the profile, bought in the shop. */
@Composable
fun ProfileBackground(id: String, modifier: Modifier) {
    val p = pal
    val brush = when (id) {
        "bg_dusk" -> Brush.verticalGradient(listOf(Color(0xFF2B1A4A), Color(0xFFB0476B), Color(0xFFFF9A5C)))
        "bg_aurora" -> Brush.linearGradient(listOf(Color(0xFF0B2B3A), Color(0xFF1FC7A0), Color(0xFF6B5CFF), Color(0xFF0B1A2E)))
        "bg_cosmos" -> Brush.radialGradient(listOf(Color(0xFF3A2470), Color(0xFF120A2A), Color(0xFF05030D)))
        "bg_ember" -> Brush.verticalGradient(listOf(Color(0xFF1A0C08), Color(0xFF5A1A0C), Color(0xFFFF6B2B)))
        "bg_snow" -> Brush.verticalGradient(listOf(Color(0xFF0A1430), Color(0xFF1C3566), Color(0xFF6E93C8)))
        else -> Brush.linearGradient(listOf(p.primary.copy(alpha = 0.55f), p.secondary.copy(alpha = 0.35f), p.surface))
    }
    Box(modifier.background(brush)) {
        if (id == "bg_cosmos" || id == "bg_aurora" || id == "bg_ember" || id == "bg_snow") {
            Stars(id, Modifier.fillMaxSize())
        }
    }
}
