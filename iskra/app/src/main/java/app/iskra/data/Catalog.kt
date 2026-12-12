package app.iskra.data

// ---------------------------------------------------------------- achievements

enum class Tier(val title: String, val coins: Int) {
    BRONZE("Бронза", 25), SILVER("Серебро", 75), GOLD("Золото", 200), PLATINUM("Платина", 500), SECRET("Секрет", 150)
}

enum class Metric { BEST_STREAK, COMPLETIONS, FOCUS_MINUTES, PERFECT_DAYS, LEVEL, CHALLENGES, EARNED, HABITS_CREATED, BOSSES }

data class Family(
    val key: String,
    val title: String,
    val emoji: String,
    val metric: Metric,
    val thresholds: List<Int>,
    val describe: (Int) -> String,
)

data class Achievement(
    val id: String,
    val title: String,
    val description: String,
    val emoji: String,
    val tier: Tier,
    val family: String? = null,
    val threshold: Int = 0,
    val hint: String = "",
) {
    val secret: Boolean get() = tier == Tier.SECRET
}

object Achievements {
    private val tiers = listOf(Tier.BRONZE, Tier.SILVER, Tier.GOLD, Tier.PLATINUM)

    val families = listOf(
        Family("streak", "Без пропусков", "🔥", Metric.BEST_STREAK, listOf(3, 7, 30, 100)) { "Стрик $it ${plural(it, "день", "дня", "дней")}" },
        Family("done", "Человек дела", "✅", Metric.COMPLETIONS, listOf(10, 50, 250, 1000)) { "Выполни $it ${plural(it, "задачу", "задачи", "задач")}" },
        Family("focus", "Глубокий фокус", "⏱️", Metric.FOCUS_MINUTES, listOf(60, 600, 3000, 12000)) { "Набери ${it / 60} ${plural(it / 60, "час", "часа", "часов")} фокуса" },
        Family("perfect", "Идеальные дни", "💎", Metric.PERFECT_DAYS, listOf(1, 7, 30, 100)) { "$it ${plural(it, "идеальный день", "идеальных дня", "идеальных дней")}" },
        Family("level", "Рост", "🚀", Metric.LEVEL, listOf(5, 10, 20, 30)) { "Достигни $it уровня" },
        Family("challenge", "Испытатель", "🎯", Metric.CHALLENGES, listOf(5, 25, 100, 300)) { "Пройди $it ${plural(it, "испытание", "испытания", "испытаний")}" },
        Family("earned", "Копилка", "🪙", Metric.EARNED, listOf(500, 2500, 10000, 50000)) { "Заработай ${formatNum(it)} ✦ за всё время" },
        Family("habits", "Архитектор", "🧱", Metric.HABITS_CREATED, listOf(1, 3, 7, 15)) { "Создай $it ${plural(it, "привычку", "привычки", "привычек")}" },
        Family("boss", "Охотник на боссов", "🗡️", Metric.BOSSES, listOf(1, 5, 15, 40)) { "Победи $it ${plural(it, "босса", "боссов", "боссов")} недели" },
    )

    val tiered: List<Achievement> = families.flatMap { f ->
        f.thresholds.mapIndexed { i, t ->
            Achievement("${f.key}_${i + 1}", f.title, f.describe(t), f.emoji, tiers[i], f.key, t)
        }
    }

    val secrets = listOf(
        Achievement("night_owl", "Ночная сова", "Выполни задачу между полуночью и 4 утра", "🦉", Tier.SECRET, hint = "Некоторые подвиги совершаются, когда все спят"),
        Achievement("early_bird", "Жаворонок", "Выполни задачу между 4 и 6 утра", "🐦", Tier.SECRET, hint = "Кто рано встаёт…"),
        Achievement("marathon", "Марафонец", "Проведи одну фокус-сессию длиной от 90 минут", "🏃", Tier.SECRET, hint = "Длинная дистанция требует терпения"),
        Achievement("phoenix", "Феникс", "Потеряй стрик от 5 дней и снова дойди до 7", "🦅", Tier.SECRET, hint = "Из пепла…"),
        Achievement("perfectionist", "Перфекционист", "7 идеальных дней подряд", "💠", Tier.SECRET, hint = "Безупречность — тоже привычка"),
        Achievement("weekend", "Воин выходных", "Идеальные суббота и воскресенье подряд", "⚔️", Tier.SECRET, hint = "Выходные — не повод сдаваться"),
        Achievement("shopaholic", "Шопоголик", "Соверши 10 покупок в магазине", "🛍️", Tier.SECRET, hint = "Магазин скучает по тебе"),
        Achievement("hoarder", "Дракон на золоте", "Накопи 2 000 ✦ одновременно", "🐉", Tier.SECRET, hint = "Драконы любят копить"),
        Achievement("friday13", "Пятница, 13-е", "Выполни задачу в пятницу 13-го", "🐈", Tier.SECRET, hint = "Суеверия — не для тебя"),
        Achievement("new_year", "Новогоднее чудо", "Выполни задачу 1 января", "🎄", Tier.SECRET, hint = "Новый год — новые…"),
        Achievement("tapper", "Не трогай огонь!", "Потыкай в Искорку 50 раз", "👆", Tier.SECRET, hint = "Искорка боится щекотки"),
        Achievement("ice_age", "Ледниковый период", "Держи 5 заморозок одновременно", "🧊", Tier.SECRET, hint = "Холодный расчёт"),
        Achievement("comeback", "Возвращение", "Вернись после недели перерыва и выполни задачу", "🔄", Tier.SECRET, hint = "Никогда не поздно начать снова"),
        Achievement("juggler", "Жонглёр", "Выполни 6 разных задач за один день", "🤹", Tier.SECRET, hint = "Много дел — не проблема"),
        Achievement("dawn", "Рассвет", "Закрой все задачи дня до 9 утра", "🌅", Tier.SECRET, hint = "Весь день впереди"),
        Achievement("fashion", "Модник", "Надень на Искорку 3 аксессуара сразу", "🎩", Tier.SECRET, hint = "Искорка хочет приодеться"),
        Achievement("lucky", "Счастливчик", "Выбей джекпот из сундука удачи", "🍀", Tier.SECRET, hint = "Удача любит смелых"),
        Achievement("blitz", "Блицкриг", "Победи босса недели до четверга", "⚡", Tier.SECRET, hint = "Зачем ждать воскресенья?"),
    )

    val all: List<Achievement> = tiered + secrets
    private val byId = all.associateBy { it.id }
    fun get(id: String): Achievement? = byId[id]
}

// ---------------------------------------------------------------- shop

enum class ItemKind { CONSUMABLE, ACCESSORY, THEME, BACKGROUND }
enum class Slot(val title: String) { HEAD("Голова"), FACE("Лицо"), NECK("Шея") }

data class ShopItem(
    val id: String,
    val name: String,
    val emoji: String,
    val price: Int,
    val kind: ItemKind,
    val slot: Slot? = null,
    val requires: String? = null,
    val description: String = "",
)

data class ThemeColors(val primary: Long, val secondary: Long)

object Shop {
    const val FREEZE = "freeze"
    const val BOOST = "boost"
    const val CHEST = "chest"
    const val MAX_FREEZES = 5

    val consumables = listOf(
        ShopItem(FREEZE, "Заморозка стрика", "🧊", 200, ItemKind.CONSUMABLE, description = "Сохранит стрик, если пропустишь день. Срабатывает сама"),
        ShopItem(BOOST, "Буст ×2", "⚡", 300, ItemKind.CONSUMABLE, description = "Двойные искры за задачи до конца дня"),
        ShopItem(CHEST, "Сундук удачи", "🎁", 250, ItemKind.CONSUMABLE, description = "Искры, заморозка или аксессуар. А может, джекпот?"),
    )

    val accessories = listOf(
        ShopItem("blush", "Румянец", "😊", 150, ItemKind.ACCESSORY, Slot.FACE),
        ShopItem("glasses", "Очки", "👓", 250, ItemKind.ACCESSORY, Slot.FACE),
        ShopItem("cap", "Кепка", "🧢", 300, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("bowtie", "Бабочка", "🎀", 300, ItemKind.ACCESSORY, Slot.NECK),
        ShopItem("beanie", "Шапка с помпоном", "🧶", 400, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("scarf", "Шарф", "🧣", 400, ItemKind.ACCESSORY, Slot.NECK),
        ShopItem("shades", "Тёмные очки", "🕶️", 450, ItemKind.ACCESSORY, Slot.FACE),
        ShopItem("headphones", "Наушники", "🎧", 500, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("tophat", "Цилиндр", "🎩", 650, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("mask", "Маска героя", "🦸", 650, ItemKind.ACCESSORY, Slot.FACE),
        ShopItem("horns", "Рожки", "😈", 700, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("halo", "Нимб", "😇", 900, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("crown", "Корона", "👑", 1500, ItemKind.ACCESSORY, Slot.HEAD),
        ShopItem("laurel", "Лавровый венок", "🌿", 0, ItemKind.ACCESSORY, Slot.HEAD, requires = "streak_3"),
        ShopItem("medal", "Золотая медаль", "🥇", 0, ItemKind.ACCESSORY, Slot.NECK, requires = "perfect_3"),
        ShopItem("wizard", "Шляпа мудреца", "🧙", 0, ItemKind.ACCESSORY, Slot.HEAD, requires = "focus_3"),
    )

    val themes = listOf(
        ShopItem("violet", "Фиалка", "🟣", 0, ItemKind.THEME),
        ShopItem("mint", "Мята", "🟢", 300, ItemKind.THEME),
        ShopItem("sunset", "Закат", "🟠", 400, ItemKind.THEME),
        ShopItem("ocean", "Океан", "🔵", 400, ItemKind.THEME),
        ShopItem("rose", "Роза", "🌸", 500, ItemKind.THEME),
        ShopItem("lime", "Лайм", "🍋", 500, ItemKind.THEME),
        ShopItem("neon", "Неон", "💜", 1200, ItemKind.THEME),
        ShopItem("gold", "Золото", "✨", 0, ItemKind.THEME, requires = "level_2"),
    )

    val themeColors = mapOf(
        "violet" to ThemeColors(0xFF7C5CFF, 0xFFB86BFF),
        "mint" to ThemeColors(0xFF1FC7A0, 0xFF7CE8C4),
        "sunset" to ThemeColors(0xFFFF6B3D, 0xFFFFB347),
        "ocean" to ThemeColors(0xFF2F7BFF, 0xFF4FD1FF),
        "rose" to ThemeColors(0xFFFF4F8B, 0xFFFF9EC0),
        "lime" to ThemeColors(0xFF7BC62D, 0xFFD4F25A),
        "neon" to ThemeColors(0xFF00D9FF, 0xFFFF3DCB),
        "gold" to ThemeColors(0xFFE9A622, 0xFFFFE08A),
    )

    val backgrounds = listOf(
        ShopItem("bg_default", "Классика", "⬛", 0, ItemKind.BACKGROUND),
        ShopItem("bg_dusk", "Сумерки", "🌆", 300, ItemKind.BACKGROUND),
        ShopItem("bg_aurora", "Северное сияние", "🌌", 700, ItemKind.BACKGROUND),
        ShopItem("bg_cosmos", "Космос", "🪐", 900, ItemKind.BACKGROUND),
        ShopItem("bg_ember", "Тлеющие угли", "🔥", 0, ItemKind.BACKGROUND, requires = "streak_2"),
    )

    val all = consumables + accessories + themes + backgrounds
    private val byId = all.associateBy { it.id }
    fun get(id: String): ShopItem? = byId[id]
}

// ---------------------------------------------------------------- daily challenges

data class ChallengeDef(
    val kind: String,
    val title: String,
    val description: String,
    val emoji: String,
    val reward: Int,
    val needsTimer: Boolean = false,
    val minScheduled: Int = 1,
)

object Challenges {
    val all = listOf(
        ChallengeDef("first", "Разогрев", "Выполни первую задачу дня", "🌱", 15),
        ChallengeDef("three", "Тройной удар", "Выполни 3 задачи", "🎯", 30, minScheduled = 3),
        ChallengeDef("noon", "Утренний старт", "Выполни задачу до 12:00", "☀️", 25),
        ChallengeDef("two15", "Продуктивное утро", "Выполни 2 задачи до 15:00", "⚡", 30, minScheduled = 2),
        ChallengeDef("focus30", "Фокус", "Набери 30 минут фокуса", "⏱️", 25, needsTimer = true),
        ChallengeDef("focus60", "Глубокое погружение", "Набери 60 минут фокуса", "🌊", 45, needsTimer = true),
        ChallengeDef("session25", "Помидор", "Проведи сессию таймера от 25 минут без остановки", "🍅", 30, needsTimer = true),
        ChallengeDef("all", "Полный день", "Выполни все задачи на сегодня", "🏆", 40, minScheduled = 2),
        ChallengeDef("evening", "Вечерний рывок", "Выполни задачу после 18:00", "🌙", 20),
        ChallengeDef("goal", "Огонь не гаснет", "Выполни цель дня для стрика", "🔥", 25),
    )
    private val byKind = all.associateBy { it.kind }
    fun get(kind: String): ChallengeDef? = byKind[kind]
}

// ---------------------------------------------------------------- weekly bosses

data class Boss(val name: String, val emoji: String, val color: Long, val taunts: List<String>, val defeat: String)

object Bosses {
    val all = listOf(
        Boss("Лень", "🦥", 0xFF9AA5B8, listOf("Может, завтра?", "Полежи ещё пять минут…", "Зачем стараться?"), "Лень повержена. Ты сильнее, чем думал!"),
        Boss("Прокрастинация", "🐌", 0xFF2ED47A, listOf("Сначала ещё одно видео", "Дедлайн ещё далеко…", "Начнёшь с понедельника"), "Прокрастинация больше не тормозит тебя!"),
        Boss("Диванный монстр", "🛋️", 0xFFB86BFF, listOf("Диван такой мягкий…", "Никуда не ходи", "Сядь, отдохни"), "Диван побеждён. Встал и пошёл!"),
        Boss("Скролл-гидра", "📱", 0xFF3D8BFF, listOf("Ещё одна лента — и всё", "Уведомления зовут!", "Глянь, что там нового"), "Гидра больше не отвлекает!"),
        Boss("Сонный дракон", "🐲", 0xFFFF6B3D, listOf("Зевни… и сдайся", "Сон важнее всего", "Будильник подождёт"), "Дракон уснул навсегда!"),
        Boss("Хаос", "🌀", 0xFFFF5CA8, listOf("Всё равно ничего не успеешь", "Планы — это скучно", "Делай что попало"), "Хаос упорядочен!"),
        Boss("Сладкоежка", "🍩", 0xFFFFC83D, listOf("Один пончик не повредит", "Сахар — это энергия!", "Заслужил вкусняшку"), "Сладкоежка съеден!"),
        Boss("Отговорка", "🦎", 0xFF1FC7C7, listOf("У тебя есть оправдание", "Сегодня не твой день", "Это слишком сложно"), "Отговорок больше нет!"),
    )

    fun of(index: Int): Boss = all[index.mod(all.size)]
}

// ---------------------------------------------------------------- streak milestones

data class Milestone(val days: Int, val coins: Int, val freezes: Int)

object Milestones {
    val all = listOf(
        Milestone(7, 100, 1),
        Milestone(14, 200, 0),
        Milestone(30, 300, 1),
        Milestone(50, 500, 1),
        Milestone(100, 1000, 2),
        Milestone(150, 1000, 1),
        Milestone(200, 1500, 2),
        Milestone(365, 3000, 3),
        Milestone(500, 3000, 2),
        Milestone(1000, 10000, 5),
    )

    fun next(after: Int): Milestone? = all.firstOrNull { it.days > after }
}

// ---------------------------------------------------------------- levels

object Levels {
    fun need(level: Int): Int = 100 + (level - 1) * 60

    /** Returns level, xp into the level, xp needed for the next level. */
    fun of(xp: Int): Triple<Int, Int, Int> {
        var level = 1
        var rest = xp.coerceAtLeast(0)
        while (rest >= need(level)) {
            rest -= need(level)
            level++
        }
        return Triple(level, rest, need(level))
    }

    fun title(level: Int): String = when {
        level < 3 -> "Новичок"
        level < 5 -> "Искатель"
        level < 8 -> "Практик"
        level < 12 -> "Упорный"
        level < 16 -> "Мастер привычек"
        level < 21 -> "Наставник"
        level < 30 -> "Легенда"
        else -> "Вечное пламя"
    }

    fun reward(level: Int): Int = 50 + level * 10
}

// ---------------------------------------------------------------- mascot stages

data class Stage(val index: Int, val name: String, val from: Int)

object Stages {
    val all = listOf(
        Stage(0, "Уголёк", 0),
        Stage(1, "Искорка", 1),
        Stage(2, "Огонёк", 3),
        Stage(3, "Пламя", 7),
        Stage(4, "Синее пламя", 30),
        Stage(5, "Звёздное пламя", 100),
    )

    fun of(streak: Int): Stage = all.last { streak >= it.from }
    fun next(streak: Int): Stage? = all.firstOrNull { it.from > streak }
}

// ---------------------------------------------------------------- content

data class Template(val name: String, val emoji: String, val type: HabitType, val target: Int, val unit: String, val category: Category, val color: Int)

object Content {
    val habitColors = listOf(
        0xFF7C5CFF, 0xFFFF6B6B, 0xFFFF9F43, 0xFFFFC93C, 0xFF2ED47A,
        0xFF1FC7C7, 0xFF3D8BFF, 0xFFB86BFF, 0xFFFF5CA8, 0xFF8D99AE,
    )

    val emojis = listOf(
        "🏋️", "🏃", "🚴", "🧘", "🤸", "⚽", "🏊", "🥊",
        "📚", "🎓", "✍️", "🧠", "💻", "🌍", "🎹", "🎨",
        "💧", "🍏", "🥗", "😴", "🛏️", "🚭", "💊", "🦷",
        "🌅", "🚶", "🌿", "☀️", "🧹", "💰", "📝", "📵",
        "❤️", "🙏", "🎯", "⭐", "🔥", "🎵", "📷", "🐶",
    )

    val templates = listOf(
        Template("Тренировка", "🏋️", HabitType.TIMER, 30, "", Category.SPORT, 1),
        Template("Чтение", "📚", HabitType.TIMER, 20, "", Category.MIND, 6),
        Template("Учёба", "🎓", HabitType.TIMER, 60, "", Category.STUDY, 0),
        Template("Медитация", "🧘", HabitType.TIMER, 10, "", Category.HEALTH, 7),
        Template("Вода", "💧", HabitType.COUNT, 8, "стаканов", Category.HEALTH, 5),
        Template("Прогулка", "🚶", HabitType.TIMER, 30, "", Category.HEALTH, 4),
        Template("Ранний подъём", "🌅", HabitType.CHECK, 1, "", Category.HEALTH, 3),
        Template("Без сладкого", "🍏", HabitType.CHECK, 1, "", Category.HEALTH, 4),
        Template("Иностранный язык", "🌍", HabitType.TIMER, 15, "", Category.STUDY, 6),
        Template("Дневник", "📝", HabitType.CHECK, 1, "", Category.MIND, 2),
        Template("Отжимания", "💪", HabitType.COUNT, 50, "раз", Category.SPORT, 1),
        Template("Без телефона час", "📵", HabitType.CHECK, 1, "", Category.MIND, 9),
    )

    val quotes = listOf(
        "Маленький шаг каждый день сильнее большого рывка раз в месяц.",
        "Дисциплина — это помнить, чего ты хочешь.",
        "Не жди мотивации. Начни — и она догонит.",
        "Сегодняшнее усилие — это завтрашняя лёгкость.",
        "Ты не обязан быть лучшим. Достаточно быть лучше, чем вчера.",
        "Привычки решают больше, чем цели.",
        "Пять минут — тоже прогресс. Ноль минут — нет.",
        "Огонь горит, пока в него подкладывают дрова.",
        "Самая трудная часть — начать. Остальное — инерция.",
        "Сила не в том, чтобы не падать, а в том, чтобы вставать.",
        "Каждый выполненный пункт — голос за того, кем ты хочешь стать.",
        "Медленно — тоже движение.",
        "Не разрывай цепочку. Даже маленькое звено держит её целой.",
        "Ты сильнее своих отговорок.",
        "Устал — отдохни. Но не сдавайся.",
        "Результат — это сумма скучных повторений.",
        "Через год ты скажешь себе спасибо за сегодня.",
        "Лучшее время начать было вчера. Следующее лучшее — сейчас.",
        "Фокус — это суперсила, которую можно натренировать.",
        "Великие дела складываются из обычных дней.",
        "Сделай сегодня то, о чём завтра будешь рад вспомнить.",
        "Неважно, как медленно ты идёшь, главное — не останавливаться.",
        "Мотивация заводит, привычка везёт.",
        "Одна задача за раз. Одна победа за раз.",
        "Твоё будущее строится из того, что ты делаешь сегодня.",
        "Если трудно — значит, ты растёшь.",
        "Отдых — часть плана, а не отказ от него.",
        "Каждый день — новая попытка.",
        "Хороший день начинается с одного выполненного дела.",
        "Будь тем, кто держит слово, данное себе.",
    )

    val mascotPhrases = listOf(
        "Горим! 🔥", "Ещё чуть-чуть!", "Хи-хи, щекотно!", "Ты справишься!", "Я в тебя верю ✨",
        "Не туши меня!", "Вперёд, к рекорду!", "Мы — команда!", "Ай!", "Ещё одну задачку?",
    )
}

// ---------------------------------------------------------------- text helpers

fun plural(n: Int, one: String, few: String, many: String): String {
    val a = kotlin.math.abs(n) % 100
    val b = a % 10
    return when {
        a in 11..19 -> many
        b == 1 -> one
        b in 2..4 -> few
        else -> many
    }
}

fun formatNum(n: Int): String {
    val s = kotlin.math.abs(n).toString()
    val sb = StringBuilder()
    s.forEachIndexed { i, c ->
        if (i > 0 && (s.length - i) % 3 == 0) sb.append(' ')
        sb.append(c)
    }
    return (if (n < 0) "-" else "") + sb.toString()
}

fun formatMinutes(min: Int): String = when {
    min < 60 -> "$min мин"
    min % 60 == 0 -> "${min / 60} ч"
    else -> "${min / 60} ч ${min % 60} мин"
}

object RuDate {
    val weekdaysShort = listOf("Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс")
    val weekdays = listOf("понедельник", "вторник", "среда", "четверг", "пятница", "суббота", "воскресенье")
    val monthsGen = listOf("января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря")
    val monthsShort = listOf("янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен", "окт", "ноя", "дек")

    fun long(day: Long): String {
        val d = java.time.LocalDate.ofEpochDay(day)
        return "${weekdays[d.dayOfWeek.value - 1]}, ${d.dayOfMonth} ${monthsGen[d.monthValue - 1]}"
    }

    fun short(day: Long): String {
        val d = java.time.LocalDate.ofEpochDay(day)
        return "${d.dayOfMonth} ${monthsGen[d.monthValue - 1]}"
    }

    fun time(minute: Int): String = "%02d:%02d".format(minute / 60, minute % 60)
}
