package app.iskra.data

// ---------------------------------------------------------------- achievements

enum class Tier(private val t: L, val coins: Int) {
    BRONZE(L("Бронза", "Бронза", "Bronze"), 25),
    SILVER(L("Срібло", "Серебро", "Silver"), 75),
    GOLD(L("Золото", "Золото", "Gold"), 200),
    PLATINUM(L("Платина", "Платина", "Platinum"), 500),
    SECRET(L("Секрет", "Секрет", "Secret"), 150),
    ;

    val title: String get() = t.s
}

enum class Metric { BEST_STREAK, COMPLETIONS, FOCUS_MINUTES, PERFECT_DAYS, LEVEL, CHALLENGES, EARNED, HABITS_CREATED, BOSSES }

class Family(
    val key: String,
    val titleL: L,
    val emoji: String,
    val metric: Metric,
    val thresholds: List<Int>,
    val describe: (Int) -> L,
) {
    val title: String get() = titleL.s
}

class Achievement(
    val id: String,
    private val t: L,
    private val d: L,
    val emoji: String,
    val tier: Tier,
    val family: String? = null,
    val threshold: Int = 0,
    private val h: L? = null,
) {
    val title: String get() = t.s
    val description: String get() = d.s
    val hint: String get() = h?.s ?: ""
    val secret: Boolean get() = tier == Tier.SECRET
}

object Achievements {
    private val tiers = listOf(Tier.BRONZE, Tier.SILVER, Tier.GOLD, Tier.PLATINUM)

    val families = listOf(
        Family("streak", L("Без пропусків", "Без пропусков", "No skips"), "🔥", Metric.BEST_STREAK, listOf(3, 7, 30, 100)) {
            L("Стрік $it ${pf(it, "день|дні|днів")}", "Стрик $it ${pf(it, "день|дня|дней")}", "A $it-day streak")
        },
        Family("done", L("Людина справи", "Человек дела", "Doer"), "✅", Metric.COMPLETIONS, listOf(10, 50, 250, 1000)) {
            L("Виконай $it ${pf(it, "задачу|задачі|задач")}", "Выполни $it ${pf(it, "задачу|задачи|задач")}", "Complete $it ${pf(it, "task|tasks")}")
        },
        Family("focus", L("Глибокий фокус", "Глубокий фокус", "Deep focus"), "⏱️", Metric.FOCUS_MINUTES, listOf(60, 600, 3000, 12000)) {
            val h = it / 60
            L("Набери $h ${pf(h, "годину|години|годин")} фокусу", "Набери $h ${pf(h, "час|часа|часов")} фокуса", "Reach $h ${pf(h, "hour|hours")} of focus")
        },
        Family("perfect", L("Ідеальні дні", "Идеальные дни", "Perfect days"), "💎", Metric.PERFECT_DAYS, listOf(1, 7, 30, 100)) {
            L(
                "$it ${pf(it, "ідеальний день|ідеальні дні|ідеальних днів")}",
                "$it ${pf(it, "идеальный день|идеальных дня|идеальных дней")}",
                "$it perfect ${pf(it, "day|days")}",
            )
        },
        Family("level", L("Ріст", "Рост", "Growth"), "🚀", Metric.LEVEL, listOf(5, 10, 20, 30)) {
            L("Досягни $it рівня", "Достигни $it уровня", "Reach level $it")
        },
        Family("challenge", L("Випробувач", "Испытатель", "Challenger"), "🎯", Metric.CHALLENGES, listOf(5, 25, 100, 300)) {
            L(
                "Пройди $it ${pf(it, "випробування|випробування|випробувань")}",
                "Пройди $it ${pf(it, "испытание|испытания|испытаний")}",
                "Complete $it ${pf(it, "challenge|challenges")}",
            )
        },
        Family("earned", L("Скарбничка", "Копилка", "Piggy bank"), "🪙", Metric.EARNED, listOf(500, 2500, 10000, 50000)) {
            L("Зароби ${formatNum(it)} ✦ за весь час", "Заработай ${formatNum(it)} ✦ за всё время", "Earn ${formatNum(it)} ✦ in total")
        },
        Family("habits", L("Архітектор", "Архитектор", "Architect"), "🧱", Metric.HABITS_CREATED, listOf(1, 3, 7, 15)) {
            L("Створи $it ${pf(it, "звичку|звички|звичок")}", "Создай $it ${pf(it, "привычку|привычки|привычек")}", "Create $it ${pf(it, "habit|habits")}")
        },
        Family("boss", L("Мисливець на босів", "Охотник на боссов", "Boss hunter"), "🗡️", Metric.BOSSES, listOf(1, 5, 15, 40)) {
            L(
                "Переможи $it ${pf(it, "боса|босів|босів")} тижня",
                "Победи $it ${pf(it, "босса|боссов|боссов")} недели",
                "Defeat $it weekly ${pf(it, "boss|bosses")}",
            )
        },
    )

    val tiered: List<Achievement> = families.flatMap { f ->
        f.thresholds.mapIndexed { i, t ->
            Achievement("${f.key}_${i + 1}", f.titleL, f.describe(t), f.emoji, tiers[i], f.key, t)
        }
    }

    private fun secret(id: String, emoji: String, title: L, desc: L, hint: L) = Achievement(id, title, desc, emoji, Tier.SECRET, h = hint)

    val secrets = listOf(
        secret(
            "night_owl", "🦉", L("Нічна сова", "Ночная сова", "Night owl"),
            L("Виконай задачу між північчю та 4 ранку", "Выполни задачу между полуночью и 4 утра", "Complete a task between midnight and 4 AM"),
            L("Деякі подвиги стаються, коли всі сплять", "Некоторые подвиги совершаются, когда все спят", "Some feats happen while everyone sleeps"),
        ),
        secret(
            "early_bird", "🐦", L("Жайворонок", "Жаворонок", "Early bird"),
            L("Виконай задачу між 4 і 6 ранку", "Выполни задачу между 4 и 6 утра", "Complete a task between 4 and 6 AM"),
            L("Хто рано встає…", "Кто рано встаёт…", "The early bird…"),
        ),
        secret(
            "marathon", "🏃", L("Марафонець", "Марафонец", "Marathoner"),
            L("Проведи одну фокус-сесію від 90 хвилин", "Проведи одну фокус-сессию длиной от 90 минут", "Do a single focus session of 90+ minutes"),
            L("Довга дистанція потребує терпіння", "Длинная дистанция требует терпения", "A long distance takes patience"),
        ),
        secret(
            "phoenix", "🦅", L("Фенікс", "Феникс", "Phoenix"),
            L("Втрать стрік від 5 днів і знову дійди до 7", "Потеряй стрик от 5 дней и снова дойди до 7", "Lose a 5+ day streak and get back to 7"),
            L("З попелу…", "Из пепла…", "From the ashes…"),
        ),
        secret(
            "perfectionist", "💠", L("Перфекціоніст", "Перфекционист", "Perfectionist"),
            L("7 ідеальних днів поспіль", "7 идеальных дней подряд", "7 perfect days in a row"),
            L("Бездоганність — теж звичка", "Безупречность — тоже привычка", "Flawlessness is a habit too"),
        ),
        secret(
            "weekend", "⚔️", L("Воїн вихідних", "Воин выходных", "Weekend warrior"),
            L("Ідеальні субота й неділя поспіль", "Идеальные суббота и воскресенье подряд", "A perfect Saturday and Sunday in a row"),
            L("Вихідні — не привід здаватися", "Выходные — не повод сдаваться", "Weekends are no reason to give up"),
        ),
        secret(
            "shopaholic", "🛍️", L("Шопоголік", "Шопоголик", "Shopaholic"),
            L("Зроби 10 покупок у магазині", "Соверши 10 покупок в магазине", "Make 10 purchases in the shop"),
            L("Магазин сумує за тобою", "Магазин скучает по тебе", "The shop misses you"),
        ),
        secret(
            "hoarder", "🐉", L("Дракон на золоті", "Дракон на золоте", "Dragon on gold"),
            L("Накопич 2 000 ✦ одночасно", "Накопи 2 000 ✦ одновременно", "Hold 2 000 ✦ at once"),
            L("Дракони люблять накопичувати", "Драконы любят копить", "Dragons love to hoard"),
        ),
        secret(
            "friday13", "🐈", L("П’ятниця, 13-те", "Пятница, 13-е", "Friday the 13th"),
            L("Виконай задачу в п’ятницю 13-го", "Выполни задачу в пятницу 13-го", "Complete a task on Friday the 13th"),
            L("Забобони — не для тебе", "Суеверия — не для тебя", "Superstitions aren't for you"),
        ),
        secret(
            "new_year", "🎄", L("Новорічне диво", "Новогоднее чудо", "New Year miracle"),
            L("Виконай задачу 1 січня", "Выполни задачу 1 января", "Complete a task on January 1"),
            L("Новий рік — нові…", "Новый год — новые…", "New year, new…"),
        ),
        secret(
            "tapper", "👆", L("Не чіпай вогонь!", "Не трогай огонь!", "Don't touch the fire!"),
            L("Потицяй в Іскорку 50 разів", "Потыкай в Искорку 50 раз", "Poke Sparky 50 times"),
            L("Іскорка боїться лоскоту", "Искорка боится щекотки", "Sparky is ticklish"),
        ),
        secret(
            "ice_age", "🧊", L("Льодовиковий період", "Ледниковый период", "Ice age"),
            L("Тримай 5 заморозок одночасно", "Держи 5 заморозок одновременно", "Hold 5 freezes at once"),
            L("Холодний розрахунок", "Холодный расчёт", "Cold calculation"),
        ),
        secret(
            "comeback", "🔄", L("Повернення", "Возвращение", "Comeback"),
            L("Повернися після тижня перерви й виконай задачу", "Вернись после недели перерыва и выполни задачу", "Come back after a week off and complete a task"),
            L("Ніколи не пізно почати знову", "Никогда не поздно начать снова", "It's never too late to start again"),
        ),
        secret(
            "juggler", "🤹", L("Жонглер", "Жонглёр", "Juggler"),
            L("Виконай 6 різних задач за один день", "Выполни 6 разных задач за один день", "Complete 6 different tasks in one day"),
            L("Багато справ — не проблема", "Много дел — не проблема", "Lots to do? No problem"),
        ),
        secret(
            "dawn", "🌅", L("Світанок", "Рассвет", "Dawn"),
            L("Закрий усі задачі дня до 9 ранку", "Закрой все задачи дня до 9 утра", "Finish all of the day's tasks before 9 AM"),
            L("Увесь день попереду", "Весь день впереди", "The whole day ahead"),
        ),
        secret(
            "fashion", "🎩", L("Модник", "Модник", "Fashionista"),
            L("Вдягни на Іскорку 3 аксесуари одразу", "Надень на Искорку 3 аксессуара сразу", "Put 3 accessories on Sparky at once"),
            L("Іскорка хоче причепуритися", "Искорка хочет приодеться", "Sparky wants to dress up"),
        ),
        secret(
            "lucky", "🍀", L("Щасливчик", "Счастливчик", "Lucky one"),
            L("Вибий джекпот зі скрині удачі", "Выбей джекпот из сундука удачи", "Hit the jackpot in a lucky chest"),
            L("Удача любить сміливих", "Удача любит смелых", "Fortune favours the bold"),
        ),
        secret(
            "blitz", "⚡", L("Бліцкриг", "Блицкриг", "Blitz"),
            L("Переможи боса тижня до четверга", "Победи босса недели до четверга", "Defeat the weekly boss before Thursday"),
            L("Навіщо чекати неділі?", "Зачем ждать воскресенья?", "Why wait for Sunday?"),
        ),
    )

    val all: List<Achievement> = tiered + secrets
    private val byId = all.associateBy { it.id }
    fun get(id: String): Achievement? = byId[id]
}

// ---------------------------------------------------------------- shop

enum class ItemKind { CONSUMABLE, ACCESSORY, THEME, BACKGROUND }

enum class Slot(private val t: L) {
    HEAD(L("Голова", "Голова", "Head")),
    FACE(L("Обличчя", "Лицо", "Face")),
    NECK(L("Шия", "Шея", "Neck")),
    ;

    val title: String get() = t.s
}

class ShopItem(
    val id: String,
    private val n: L,
    val emoji: String,
    val price: Int,
    val kind: ItemKind,
    val slot: Slot? = null,
    val requires: String? = null,
    private val d: L? = null,
    /** Part of the New Year collection. */
    val seasonal: Boolean = false,
) {
    val name: String get() = n.s
    val description: String get() = d?.s ?: ""
}

data class ThemeColors(val primary: Long, val secondary: Long)

object Shop {
    const val FREEZE = "freeze"
    const val BOOST = "boost"
    const val CHEST = "chest"
    const val MAX_FREEZES = 5

    val consumables = listOf(
        ShopItem(
            FREEZE, L("Заморозка стріку", "Заморозка стрика", "Streak freeze"), "🧊", 200, ItemKind.CONSUMABLE,
            d = L("Збереже стрік, якщо пропустиш день. Спрацьовує сама", "Сохранит стрик, если пропустишь день. Срабатывает сама", "Saves your streak if you miss a day. Works on its own"),
        ),
        ShopItem(
            BOOST, L("Буст ×2", "Буст ×2", "Boost ×2"), "⚡", 300, ItemKind.CONSUMABLE,
            d = L("Подвійні іскри за задачі до кінця дня", "Двойные искры за задачи до конца дня", "Double sparks for tasks until the end of the day"),
        ),
        ShopItem(
            CHEST, L("Скриня удачі", "Сундук удачи", "Lucky chest"), "🎁", 250, ItemKind.CONSUMABLE,
            d = L("Іскри, заморозка чи аксесуар. А може, джекпот?", "Искры, заморозка или аксессуар. А может, джекпот?", "Sparks, a freeze or an accessory. Or maybe a jackpot?"),
        ),
    )

    private fun acc(id: String, n: L, emoji: String, price: Int, slot: Slot, requires: String? = null, seasonal: Boolean = false) =
        ShopItem(id, n, emoji, price, ItemKind.ACCESSORY, slot, requires, seasonal = seasonal)

    val accessories = listOf(
        acc("blush", L("Рум’янець", "Румянец", "Blush"), "😊", 150, Slot.FACE),
        acc("glasses", L("Окуляри", "Очки", "Glasses"), "👓", 250, Slot.FACE),
        acc("cap", L("Кепка", "Кепка", "Cap"), "🧢", 300, Slot.HEAD),
        acc("bowtie", L("Метелик", "Бабочка", "Bow tie"), "🎀", 300, Slot.NECK),
        acc("eyepatch", L("Пов’язка пірата", "Повязка пирата", "Pirate eyepatch"), "🏴‍☠️", 350, Slot.FACE),
        acc("beanie", L("Шапка з помпоном", "Шапка с помпоном", "Pom-pom beanie"), "🧶", 400, Slot.HEAD),
        acc("scarf", L("Шарф", "Шарф", "Scarf"), "🧣", 400, Slot.NECK),
        acc("flowers", L("Вінок із квітів", "Венок из цветов", "Flower crown"), "🌼", 400, Slot.HEAD),
        acc("monocle", L("Монокль", "Монокль", "Monocle"), "🧐", 400, Slot.FACE),
        acc("shades", L("Темні окуляри", "Тёмные очки", "Sunglasses"), "🕶️", 450, Slot.FACE),
        acc("headphones", L("Навушники", "Наушники", "Headphones"), "🎧", 500, Slot.HEAD),
        acc("tophat", L("Циліндр", "Цилиндр", "Top hat"), "🎩", 650, Slot.HEAD),
        acc("mask", L("Маска героя", "Маска героя", "Hero mask"), "🦸", 650, Slot.FACE),
        acc("horns", L("Ріжки", "Рожки", "Horns"), "😈", 700, Slot.HEAD),
        acc("halo", L("Німб", "Нимб", "Halo"), "😇", 900, Slot.HEAD),
        acc("crown", L("Корона", "Корона", "Crown"), "👑", 1500, Slot.HEAD),
        // the New Year collection
        acc("santa", L("Шапка Санти", "Шапка Деда Мороза", "Santa hat"), "🎅", 500, Slot.HEAD, seasonal = true),
        acc("antlers", L("Оленячі роги", "Оленьи рога", "Reindeer antlers"), "🦌", 450, Slot.HEAD, seasonal = true),
        acc("elf", L("Шапка ельфа", "Шапка эльфа", "Elf hat"), "🧝", 450, Slot.HEAD, seasonal = true),
        acc("xstar", L("Різдвяна зірка", "Рождественская звезда", "Christmas star"), "⭐", 600, Slot.HEAD, seasonal = true),
        acc("rudolph", L("Червоний носик", "Красный носик", "Red nose"), "🔴", 250, Slot.FACE, seasonal = true),
        acc("garland", L("Гірлянда", "Гирлянда", "Fairy lights"), "💡", 400, Slot.NECK, seasonal = true),
        acc("knit", L("Новорічний шарф", "Новогодний шарф", "Holiday scarf"), "❄️", 350, Slot.NECK, seasonal = true),
        // exclusives, unlocked by achievements
        acc("laurel", L("Лавровий вінок", "Лавровый венок", "Laurel wreath"), "🌿", 0, Slot.HEAD, requires = "streak_3"),
        acc("medal", L("Золота медаль", "Золотая медаль", "Gold medal"), "🥇", 0, Slot.NECK, requires = "perfect_3"),
        acc("wizard", L("Капелюх мудреця", "Шляпа мудреца", "Wizard hat"), "🧙", 0, Slot.HEAD, requires = "focus_3"),
    )

    val themes = listOf(
        ShopItem("violet", L("Фіалка", "Фиалка", "Violet"), "🟣", 0, ItemKind.THEME),
        ShopItem("mint", L("М’ята", "Мята", "Mint"), "🟢", 300, ItemKind.THEME),
        ShopItem("sunset", L("Захід сонця", "Закат", "Sunset"), "🟠", 400, ItemKind.THEME),
        ShopItem("ocean", L("Океан", "Океан", "Ocean"), "🔵", 400, ItemKind.THEME),
        ShopItem("rose", L("Троянда", "Роза", "Rose"), "🌸", 500, ItemKind.THEME),
        ShopItem("lime", L("Лайм", "Лайм", "Lime"), "🍋", 500, ItemKind.THEME),
        ShopItem("neon", L("Неон", "Неон", "Neon"), "💜", 1200, ItemKind.THEME),
        ShopItem("gold", L("Золото", "Золото", "Gold"), "✨", 0, ItemKind.THEME, requires = "level_2"),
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
        ShopItem("bg_default", L("Класика", "Классика", "Classic"), "⬛", 0, ItemKind.BACKGROUND),
        ShopItem("bg_dusk", L("Сутінки", "Сумерки", "Dusk"), "🌆", 300, ItemKind.BACKGROUND),
        ShopItem("bg_snow", L("Сніжна ніч", "Снежная ночь", "Snowy night"), "❄️", 500, ItemKind.BACKGROUND, seasonal = true),
        ShopItem("bg_aurora", L("Північне сяйво", "Северное сияние", "Aurora"), "🌌", 700, ItemKind.BACKGROUND),
        ShopItem("bg_cosmos", L("Космос", "Космос", "Cosmos"), "🪐", 900, ItemKind.BACKGROUND),
        ShopItem("bg_ember", L("Тліюче вугілля", "Тлеющие угли", "Embers"), "🔥", 0, ItemKind.BACKGROUND, requires = "streak_2"),
    )

    val all = consumables + accessories + themes + backgrounds
    private val byId = all.associateBy { it.id }
    fun get(id: String): ShopItem? = byId[id]
}

// ---------------------------------------------------------------- daily challenges

class ChallengeDef(
    val kind: String,
    private val t: L,
    private val d: L,
    val emoji: String,
    val reward: Int,
    val needsTimer: Boolean = false,
    val minScheduled: Int = 1,
) {
    val title: String get() = t.s
    val description: String get() = d.s
}

object Challenges {
    val all = listOf(
        ChallengeDef("first", L("Розминка", "Разогрев", "Warm-up"), L("Виконай першу задачу дня", "Выполни первую задачу дня", "Complete your first task of the day"), "🌱", 15),
        ChallengeDef("three", L("Потрійний удар", "Тройной удар", "Triple strike"), L("Виконай 3 задачі", "Выполни 3 задачи", "Complete 3 tasks"), "🎯", 30, minScheduled = 3),
        ChallengeDef("noon", L("Ранковий старт", "Утренний старт", "Morning start"), L("Виконай задачу до 12:00", "Выполни задачу до 12:00", "Complete a task before 12:00"), "☀️", 25),
        ChallengeDef("two15", L("Продуктивний ранок", "Продуктивное утро", "Productive morning"), L("Виконай 2 задачі до 15:00", "Выполни 2 задачи до 15:00", "Complete 2 tasks before 15:00"), "⚡", 30, minScheduled = 2),
        ChallengeDef("focus30", L("Фокус", "Фокус", "Focus"), L("Набери 30 хвилин фокусу", "Набери 30 минут фокуса", "Get 30 minutes of focus"), "⏱️", 25, needsTimer = true),
        ChallengeDef("focus60", L("Глибоке занурення", "Глубокое погружение", "Deep dive"), L("Набери 60 хвилин фокусу", "Набери 60 минут фокуса", "Get 60 minutes of focus"), "🌊", 45, needsTimer = true),
        ChallengeDef(
            "session25", L("Помідор", "Помидор", "Pomodoro"),
            L("Проведи сесію таймера від 25 хвилин без зупинки", "Проведи сессию таймера от 25 минут без остановки", "Run a timer session of 25+ minutes without stopping"),
            "🍅", 30, needsTimer = true,
        ),
        ChallengeDef("all", L("Повний день", "Полный день", "Full day"), L("Виконай усі задачі на сьогодні", "Выполни все задачи на сегодня", "Complete all of today's tasks"), "🏆", 40, minScheduled = 2),
        ChallengeDef("evening", L("Вечірній ривок", "Вечерний рывок", "Evening push"), L("Виконай задачу після 18:00", "Выполни задачу после 18:00", "Complete a task after 18:00"), "🌙", 20),
        ChallengeDef("goal", L("Вогонь не гасне", "Огонь не гаснет", "Keep the fire"), L("Виконай ціль дня для стріку", "Выполни цель дня для стрика", "Reach the daily goal for your streak"), "🔥", 25),
    )
    private val byKind = all.associateBy { it.kind }
    fun get(kind: String): ChallengeDef? = byKind[kind]
}

// ---------------------------------------------------------------- weekly bosses

class Boss(private val n: L, val emoji: String, val color: Long, private val t: List<L>, private val d: L) {
    val name: String get() = n.s
    val taunts: List<String> get() = t.map { it.s }
    val defeat: String get() = d.s
}

object Bosses {
    val all = listOf(
        Boss(
            L("Лінь", "Лень", "Sloth"), "🦥", 0xFF9AA5B8,
            listOf(
                L("Може, завтра?", "Может, завтра?", "Maybe tomorrow?"),
                L("Полеж ще п’ять хвилин…", "Полежи ещё пять минут…", "Five more minutes in bed…"),
                L("Навіщо старатися?", "Зачем стараться?", "Why even try?"),
            ),
            L("Лінь переможено. Ти сильніший, ніж думав!", "Лень повержена. Ты сильнее, чем думал!", "Sloth is beaten. You're stronger than you thought!"),
        ),
        Boss(
            L("Прокрастинація", "Прокрастинация", "Procrastination"), "🐌", 0xFF2ED47A,
            listOf(
                L("Спершу ще одне відео", "Сначала ещё одно видео", "Just one more video first"),
                L("Дедлайн ще далеко…", "Дедлайн ещё далеко…", "The deadline is still far away…"),
                L("Почнеш з понеділка", "Начнёшь с понедельника", "Start on Monday"),
            ),
            L("Прокрастинація більше тебе не гальмує!", "Прокрастинация больше не тормозит тебя!", "Procrastination no longer slows you down!"),
        ),
        Boss(
            L("Диванний монстр", "Диванный монстр", "Couch monster"), "🛋️", 0xFFB86BFF,
            listOf(
                L("Диван такий м’який…", "Диван такой мягкий…", "The couch is so soft…"),
                L("Нікуди не йди", "Никуда не ходи", "Don't go anywhere"),
                L("Сядь, відпочинь", "Сядь, отдохни", "Sit down, relax"),
            ),
            L("Диван переможено. Встав і пішов!", "Диван побеждён. Встал и пошёл!", "The couch is beaten. Up and away!"),
        ),
        Boss(
            L("Скрол-гідра", "Скролл-гидра", "Scroll hydra"), "📱", 0xFF3D8BFF,
            listOf(
                L("Ще одна стрічка — і все", "Ещё одна лента — и всё", "One more feed and that's it"),
                L("Сповіщення кличуть!", "Уведомления зовут!", "Notifications are calling!"),
                L("Глянь, що там нового", "Глянь, что там нового", "See what's new"),
            ),
            L("Гідра більше не відволікає!", "Гидра больше не отвлекает!", "The hydra no longer distracts you!"),
        ),
        Boss(
            L("Сонний дракон", "Сонный дракон", "Sleepy dragon"), "🐲", 0xFFFF6B3D,
            listOf(
                L("Позіхни… і здайся", "Зевни… и сдайся", "Yawn… and give up"),
                L("Сон важливіший за все", "Сон важнее всего", "Sleep matters most"),
                L("Будильник почекає", "Будильник подождёт", "The alarm can wait"),
            ),
            L("Дракон заснув назавжди!", "Дракон уснул навсегда!", "The dragon is asleep for good!"),
        ),
        Boss(
            L("Хаос", "Хаос", "Chaos"), "🌀", 0xFFFF5CA8,
            listOf(
                L("Однаково нічого не встигнеш", "Всё равно ничего не успеешь", "You won't make it anyway"),
                L("Плани — це нудно", "Планы — это скучно", "Plans are boring"),
                L("Роби що завгодно", "Делай что попало", "Just do whatever"),
            ),
            L("Хаос упорядковано!", "Хаос упорядочен!", "Chaos is in order now!"),
        ),
        Boss(
            L("Ласун", "Сладкоежка", "Sweet tooth"), "🍩", 0xFFFFC83D,
            listOf(
                L("Один пончик не зашкодить", "Один пончик не повредит", "One donut won't hurt"),
                L("Цукор — це енергія!", "Сахар — это энергия!", "Sugar is energy!"),
                L("Заслужив смаколик", "Заслужил вкусняшку", "You deserve a treat"),
            ),
            L("Ласуна з’їдено!", "Сладкоежка съеден!", "Sweet tooth got eaten!"),
        ),
        Boss(
            L("Відмовка", "Отговорка", "Excuse"), "🦎", 0xFF1FC7C7,
            listOf(
                L("У тебе є виправдання", "У тебя есть оправдание", "You have an excuse"),
                L("Сьогодні не твій день", "Сегодня не твой день", "It's not your day"),
                L("Це занадто складно", "Это слишком сложно", "It's too hard"),
            ),
            L("Відмовок більше немає!", "Отговорок больше нет!", "No more excuses!"),
        ),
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
        level < 3 -> tr("Новачок", "Новичок", "Newbie")
        level < 5 -> tr("Шукач", "Искатель", "Seeker")
        level < 8 -> tr("Практик", "Практик", "Practitioner")
        level < 12 -> tr("Наполегливий", "Упорный", "Persistent")
        level < 16 -> tr("Майстер звичок", "Мастер привычек", "Habit master")
        level < 21 -> tr("Наставник", "Наставник", "Mentor")
        level < 30 -> tr("Легенда", "Легенда", "Legend")
        else -> tr("Вічне полум’я", "Вечное пламя", "Eternal flame")
    }

    fun reward(level: Int): Int = 50 + level * 10
}

// ---------------------------------------------------------------- mascot stages

class Stage(val index: Int, private val n: L, val from: Int) {
    val name: String get() = n.s
}

object Stages {
    val all = listOf(
        Stage(0, L("Вуглик", "Уголёк", "Ember"), 0),
        Stage(1, L("Іскорка", "Искорка", "Spark"), 1),
        Stage(2, L("Вогник", "Огонёк", "Flicker"), 3),
        Stage(3, L("Полум’я", "Пламя", "Flame"), 7),
        Stage(4, L("Синє полум’я", "Синее пламя", "Blue flame"), 30),
        Stage(5, L("Зоряне полум’я", "Звёздное пламя", "Star flame"), 100),
    )

    fun of(streak: Int): Stage = all.last { streak >= it.from }
    fun next(streak: Int): Stage? = all.firstOrNull { it.from > streak }
}

/** The mascot's name in the current language. */
val mascotName: String get() = tr("Іскорка", "Искорка", "Sparky")

// ---------------------------------------------------------------- content

class Template(
    private val n: L,
    val emoji: String,
    val type: HabitType,
    val target: Double,
    private val u: L?,
    val category: Category,
    val color: Int,
    val step: Double = 1.0,
) {
    val name: String get() = n.s
    val unit: String get() = u?.s ?: ""
}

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
        Template(L("Тренування", "Тренировка", "Workout"), "🏋️", HabitType.TIMER, 30.0, null, Category.SPORT, 1),
        Template(L("Читання", "Чтение", "Reading"), "📚", HabitType.TIMER, 20.0, null, Category.MIND, 6),
        Template(L("Навчання", "Учёба", "Study"), "🎓", HabitType.TIMER, 60.0, null, Category.STUDY, 0),
        Template(L("Медитація", "Медитация", "Meditation"), "🧘", HabitType.TIMER, 10.0, null, Category.HEALTH, 7),
        Template(L("Вода", "Вода", "Water"), "💧", HabitType.COUNT, 8.0, L("склянок", "стаканов", "glasses"), Category.HEALTH, 5),
        Template(L("Прогулянка", "Прогулка", "Walk"), "🚶", HabitType.TIMER, 30.0, null, Category.HEALTH, 4),
        Template(L("Ранній підйом", "Ранний подъём", "Early rise"), "🌅", HabitType.CHECK, 1.0, null, Category.HEALTH, 3),
        Template(L("Без солодкого", "Без сладкого", "No sweets"), "🍏", HabitType.CHECK, 1.0, null, Category.HEALTH, 4),
        Template(L("Іноземна мова", "Иностранный язык", "Foreign language"), "🌍", HabitType.TIMER, 15.0, null, Category.STUDY, 6),
        Template(L("Щоденник", "Дневник", "Journal"), "📝", HabitType.CHECK, 1.0, null, Category.MIND, 2),
        Template(L("Віджимання", "Отжимания", "Push-ups"), "💪", HabitType.COUNT, 50.0, L("разів", "раз", "reps"), Category.SPORT, 1, step = 10.0),
        Template(L("Година без телефону", "Час без телефона", "Phone-free hour"), "📵", HabitType.CHECK, 1.0, null, Category.MIND, 9),
        Template(L("Пробіжка", "Пробежка", "Run"), "🏃", HabitType.COUNT, 3.0, L("км", "км", "km"), Category.SPORT, 2, step = 0.5),
    )

    private val quoteTexts = listOf(
        L("Маленький крок щодня сильніший за великий ривок раз на місяць.", "Маленький шаг каждый день сильнее большого рывка раз в месяц.", "A small step every day beats a big leap once a month."),
        L("Дисципліна — це пам’ятати, чого ти хочеш.", "Дисциплина — это помнить, чего ты хочешь.", "Discipline is remembering what you want."),
        L("Не чекай мотивації. Почни — і вона наздожене.", "Не жди мотивации. Начни — и она догонит.", "Don't wait for motivation. Start, and it will catch up."),
        L("Сьогоднішнє зусилля — це завтрашня легкість.", "Сегодняшнее усилие — это завтрашняя лёгкость.", "Today's effort is tomorrow's ease."),
        L("Ти не мусиш бути найкращим. Досить бути кращим, ніж учора.", "Ты не обязан быть лучшим. Достаточно быть лучше, чем вчера.", "You don't have to be the best. Just better than yesterday."),
        L("Звички вирішують більше, ніж цілі.", "Привычки решают больше, чем цели.", "Habits matter more than goals."),
        L("П’ять хвилин — теж прогрес. Нуль хвилин — ні.", "Пять минут — тоже прогресс. Ноль минут — нет.", "Five minutes is progress. Zero minutes isn't."),
        L("Вогонь горить, поки в нього підкладають дрова.", "Огонь горит, пока в него подкладывают дрова.", "A fire burns as long as you feed it wood."),
        L("Найважче — почати. Решта — інерція.", "Самая трудная часть — начать. Остальное — инерция.", "The hardest part is starting. The rest is momentum."),
        L("Сила не в тому, щоб не падати, а в тому, щоб підніматися.", "Сила не в том, чтобы не падать, а в том, чтобы вставать.", "Strength isn't never falling. It's getting back up."),
        L("Кожен виконаний пункт — голос за того, ким ти хочеш стати.", "Каждый выполненный пункт — голос за того, кем ты хочешь стать.", "Every task you finish is a vote for who you want to become."),
        L("Повільно — теж рух.", "Медленно — тоже движение.", "Slow is still moving."),
        L("Не розривай ланцюжок. Навіть маленька ланка тримає його цілим.", "Не разрывай цепочку. Даже маленькое звено держит её целой.", "Don't break the chain. Even a small link holds it together."),
        L("Ти сильніший за свої відмовки.", "Ты сильнее своих отговорок.", "You're stronger than your excuses."),
        L("Втомився — відпочинь. Але не здавайся.", "Устал — отдохни. Но не сдавайся.", "Tired? Rest. But don't quit."),
        L("Результат — це сума нудних повторень.", "Результат — это сумма скучных повторений.", "Results are the sum of boring repetitions."),
        L("За рік ти скажеш собі дякую за сьогодні.", "Через год ты скажешь себе спасибо за сегодня.", "A year from now you'll thank yourself for today."),
        L("Найкращий час почати був учора. Наступний найкращий — зараз.", "Лучшее время начать было вчера. Следующее лучшее — сейчас.", "The best time to start was yesterday. The next best is now."),
        L("Фокус — це суперсила, яку можна натренувати.", "Фокус — это суперсила, которую можно натренировать.", "Focus is a superpower you can train."),
        L("Великі справи складаються зі звичайних днів.", "Великие дела складываются из обычных дней.", "Great things are made of ordinary days."),
        L("Зроби сьогодні те, що завтра радітимеш згадати.", "Сделай сегодня то, о чём завтра будешь рад вспомнить.", "Do something today you'll be glad to remember tomorrow."),
        L("Неважливо, як повільно ти йдеш, головне — не зупинятися.", "Неважно, как медленно ты идёшь, главное — не останавливаться.", "It doesn't matter how slowly you go, as long as you don't stop."),
        L("Мотивація заводить, звичка везе.", "Мотивация заводит, привычка везёт.", "Motivation gets you going, habit keeps you going."),
        L("Одна задача за раз. Одна перемога за раз.", "Одна задача за раз. Одна победа за раз.", "One task at a time. One win at a time."),
        L("Твоє майбутнє будується з того, що ти робиш сьогодні.", "Твоё будущее строится из того, что ты делаешь сегодня.", "Your future is built from what you do today."),
        L("Якщо важко — отже, ти ростеш.", "Если трудно — значит, ты растёшь.", "If it's hard, you're growing."),
        L("Відпочинок — частина плану, а не відмова від нього.", "Отдых — часть плана, а не отказ от него.", "Rest is part of the plan, not a break from it."),
        L("Кожен день — нова спроба.", "Каждый день — новая попытка.", "Every day is a new try."),
        L("Добрий день починається з однієї виконаної справи.", "Хороший день начинается с одного выполненного дела.", "A good day starts with one thing done."),
        L("Будь тим, хто тримає слово, дане собі.", "Будь тем, кто держит слово, данное себе.", "Be someone who keeps the promises made to yourself."),
    )

    val quotes: List<String> get() = quoteTexts.map { it.s }

    private val phrases = listOf(
        L("Горимо! 🔥", "Горим! 🔥", "We're on fire! 🔥"),
        L("Ще трішки!", "Ещё чуть-чуть!", "Almost there!"),
        L("Хі-хі, лоскотно!", "Хи-хи, щекотно!", "Hee-hee, that tickles!"),
        L("Ти впораєшся!", "Ты справишься!", "You've got this!"),
        L("Я в тебе вірю ✨", "Я в тебя верю ✨", "I believe in you ✨"),
        L("Не гаси мене!", "Не туши меня!", "Don't put me out!"),
        L("Вперед, до рекорду!", "Вперёд, к рекорду!", "On to a new record!"),
        L("Ми — команда!", "Мы — команда!", "We're a team!"),
        L("Ай!", "Ай!", "Ouch!"),
        L("Ще одну задачку?", "Ещё одну задачку?", "One more task?"),
    )

    val mascotPhrases: List<String> get() = phrases.map { it.s }
}
