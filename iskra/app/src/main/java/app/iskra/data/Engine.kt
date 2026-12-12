package app.iskra.data

import java.time.LocalDate
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.roundToLong
import kotlin.random.Random

/** One user action: the state being changed and the events it produces for the UI. */
class Tx(var s: AppState, val now: Now, val rnd: Random = Random.Default) {
    val events = mutableListOf<UiEvent>()
    val today: Long get() = now.day
    internal val extra = mutableSetOf<String>()
}

data class DayView(val scheduled: Int, val done: Int, val required: Int) {
    val goalMet: Boolean get() = scheduled > 0 && done >= required
    val perfect: Boolean get() = scheduled > 0 && done >= scheduled
}

/**
 * All game rules: rewards, streaks, freezes, levels, achievements, challenges, shop.
 * Pure Kotlin, no Android, so it is covered by plain unit tests.
 */
object Engine {

    // ------------------------------------------------------------ basics

    fun dow(day: Long): Int = LocalDate.ofEpochDay(day).dayOfWeek.value - 1

    fun isScheduled(h: Habit, day: Long): Boolean =
        !h.archived && h.createdDay <= day && ((h.days shr dow(day)) and 1) == 1

    fun activeHabits(s: AppState): List<Habit> = s.habits.filter { !it.archived }
    fun scheduled(s: AppState, day: Long): List<Habit> = s.habits.filter { isScheduled(it, day) }
    fun entry(s: AppState, day: Long, id: String): Entry? = s.logs[day]?.get(id)
    fun isDone(s: AppState, day: Long, id: String): Boolean = entry(s, day, id)?.done == true
    fun habit(s: AppState, id: String): Habit? = s.habits.firstOrNull { it.id == id }

    fun required(rule: StreakRule, n: Int): Int = when (rule) {
        StreakRule.ALL -> n
        StreakRule.HALF -> (n + 1) / 2
        StreakRule.ONE -> if (n > 0) 1 else 0
    }

    fun dayView(s: AppState, day: Long): DayView {
        val sch = scheduled(s, day)
        val done = sch.count { isDone(s, day, it.id) }
        return DayView(sch.size, done, required(s.settings.streakRule, sch.size))
    }

    /** Streak counted back from [day] inclusive over settled days. Frozen and rest days keep it without adding. */
    fun streakThrough(s: AppState, day: Long): Int {
        var n = 0
        var d = day
        while (true) {
            val r = s.records[d] ?: break
            when (r.status) {
                DayStatus.SUCCESS -> n++
                DayStatus.FROZEN, DayStatus.REST -> Unit
                DayStatus.FAIL -> return n
            }
            d--
        }
        return n
    }

    fun currentStreak(s: AppState, today: Long): Int =
        streakThrough(s, today - 1) + if (dayView(s, today).goalMet) 1 else 0

    fun streakAtRisk(s: AppState, today: Long): Boolean =
        !dayView(s, today).goalMet && today !in s.manualFreezeDays && streakThrough(s, today - 1) > 0

    fun level(s: AppState): Int = Levels.of(s.xp).first

    fun restoreCost(streak: Int): Int = min(1000, 150 + streak * 15)

    fun canRestore(s: AppState, today: Long): Boolean = s.lostStreak > 0 && s.lostStreakDay == today - 1

    fun baseCoins(h: Habit): Int = when (h.type) {
        HabitType.CHECK -> 10
        HabitType.COUNT -> 12
        HabitType.TIMER -> min(40, 6 + h.goalMinutes / 3)
    }

    fun multiplier(streak: Int): Float = 1f + min(streak, 50) / 50f

    // ------------------------------------------------------------ running an action

    /** Settles past days, runs [block], then applies level-ups and achievements. */
    fun act(state: AppState, now: Now, rnd: Random = Random.Default, block: (Tx) -> Unit = {}): Tx {
        val tx = Tx(state, now, rnd)
        process(tx)
        block(tx)
        finish(tx)
        return tx
    }

    /** Settles every finished day since the last visit: records outcomes, spends freezes, breaks streaks. */
    fun process(tx: Tx) {
        var s = tx.s
        if (!s.onboarded) return
        val today = tx.today
        if (s.processedUpTo < s.installDay - 1) s = s.copy(processedUpTo = s.installDay - 1)
        var d = s.processedUpTo + 1
        var frozen = 0
        var frozenStreak = 0
        var lost = 0
        while (d < today) {
            val v = dayView(s, d)
            var status = when {
                v.scheduled == 0 -> DayStatus.REST
                v.goalMet -> DayStatus.SUCCESS
                else -> DayStatus.FAIL
            }
            if (d in s.manualFreezeDays) {
                if (status == DayStatus.FAIL) {
                    status = DayStatus.FROZEN
                } else {
                    s = s.copy(freezes = min(Shop.MAX_FREEZES, s.freezes + 1))
                    tx.events += UiEvent.Toast(tr("Заморозка за ${Dates.short(d)} не знадобилася й повернулася", "Заморозка за ${Dates.short(d)} не понадобилась и вернулась", "The freeze for ${Dates.short(d)} wasn't needed and came back"), "🧊")
                }
            }
            if (status == DayStatus.FAIL) {
                val before = streakThrough(s, d - 1)
                if (before > 0) {
                    if (s.freezes > 0) {
                        s = s.copy(freezes = s.freezes - 1)
                        status = DayStatus.FROZEN
                        frozen++
                        frozenStreak = before
                    } else {
                        s = s.copy(
                            lostStreak = before, lostStreakDay = d,
                            maxLostPrev = s.maxLostStreak, maxLostStreak = max(s.maxLostStreak, before),
                            lostMilestone = s.lastMilestone, lastMilestone = 0,
                        )
                        lost = before
                    }
                }
            }
            s = s.copy(records = s.records + (d to DayRecord(status, v.scheduled, v.done, v.perfect)))
            d++
        }
        if (today - 1 > s.processedUpTo) s = s.copy(processedUpTo = today - 1)
        if (s.challengeDay != today || s.challengeKinds.isEmpty() && s.claimedChallenges.isEmpty()) {
            s = s.copy(challengeDay = today, challengeKinds = generateChallenges(s, today), claimedChallenges = emptySet())
        }
        tx.s = s
        if (frozen > 0) tx.events += UiEvent.FreezesUsed(frozen, frozenStreak, s.freezes)
        if (lost > 0) tx.events += UiEvent.StreakLost(lost, canRestore(s, today), restoreCost(lost))
        updateBoss(tx)
    }

    private fun finish(tx: Tx) {
        var s = tx.s
        if (!s.onboarded) return
        val cur = currentStreak(s, tx.today)
        if (cur > s.bestStreak) s = s.copy(bestStreak = cur)
        tx.s = s
        checkMilestone(tx)
        s = tx.s
        val lvl = Levels.of(s.xp).first
        if (lvl > s.levelRewarded) {
            var coins = 0
            for (l in s.levelRewarded + 1..lvl) coins += Levels.reward(l)
            s = s.copy(coins = s.coins + coins, totalEarned = s.totalEarned + coins, levelRewarded = lvl)
            tx.events += UiEvent.LevelUp(lvl, coins)
        }
        tx.s = s
        checkAchievements(tx)
    }

    // ------------------------------------------------------------ progress

    fun setProgress(tx: Tx, habitId: String, newProgress: Double, addMinutes: Int = 0) {
        var s = tx.s
        val h = habit(s, habitId) ?: return
        val day = tx.today
        val before = dayView(s, day)
        val e = entry(s, day, habitId) ?: Entry()
        val p = (newProgress.coerceIn(0.0, 99_999.0) * 1000).roundToLong() / 1000.0
        val wasDone = e.done
        val nowDone = p >= h.goal - 1e-9
        var ne = e.copy(progress = p, minutes = (e.minutes + addMinutes).coerceAtLeast(0))
        if (!wasDone && nowDone) {
            val streak = streakThrough(s, day - 1)
            val base = baseCoins(h)
            val boost = if (s.boostDay == day) 2 else 1
            val coins = (base * multiplier(streak)).roundToInt() * boost
            val xp = base * 2
            val crit = tx.rnd.nextInt(100) < 15
            val dmg = bossDamage(h) * if (crit) 2 else 1
            ne = ne.copy(done = true, doneAt = tx.now.minute, coins = coins, xp = xp, dmg = dmg)
            s = s.copy(coins = s.coins + coins, totalEarned = s.totalEarned + coins, xp = s.xp + xp)
            s = hitBoss(tx, s, dmg, crit)
            val m = tx.now.minute
            if (m < 240) tx.extra += "night_owl" else if (m < 360) tx.extra += "early_bird"
            val date = tx.now.date
            if (date.dayOfMonth == 13 && date.dayOfWeek.value == 5) tx.extra += "friday13"
            if (date.dayOfMonth == 1 && date.monthValue == 1) tx.extra += "new_year"
            if (s.lastDoneDay >= 0 && day - s.lastDoneDay >= 8) tx.extra += "comeback"
            if (day > s.lastDoneDay) s = s.copy(lastDoneDay = day)
        } else if (wasDone && !nowDone) {
            s = s.copy(
                coins = max(0, s.coins - e.coins),
                totalEarned = max(0, s.totalEarned - e.coins),
                xp = max(0, s.xp - e.xp),
            )
            val b = s.boss
            if (b != null && !b.defeated && e.dmg > 0) {
                s = s.copy(boss = b.copy(damage = max(0, b.damage - e.dmg), lastHit = 0, lastCrit = false))
            }
            ne = ne.copy(done = false, doneAt = -1, coins = 0, xp = 0, dmg = 0)
        }
        s = s.copy(logs = s.logs + (day to (s.logs[day].orEmpty() + (h.id to ne))))
        val after = dayView(s, day)
        if (after.goalMet && !before.goalMet && day !in s.celebratedDays) {
            s = s.copy(celebratedDays = s.celebratedDays + day)
            tx.s = s
            if (!checkMilestone(tx)) tx.events += UiEvent.DayComplete(currentStreak(tx.s, day))
            s = tx.s
        }
        if (after.perfect && day !in s.perfectBonusDays) {
            s = s.copy(perfectBonusDays = s.perfectBonusDays + day, coins = s.coins + 30, totalEarned = s.totalEarned + 30, xp = s.xp + 40)
            tx.events += UiEvent.PerfectDay(30)
        }
        tx.s = s
    }

    fun toggleCheck(tx: Tx, habitId: String) {
        val h = habit(tx.s, habitId) ?: return
        val e = entry(tx.s, tx.today, habitId)
        if (e?.done == true) {
            setProgress(tx, habitId, 0.0, addMinutes = -(e.minutes))
        } else {
            val add = if (h.type == HabitType.TIMER) max(0, (h.goal - (e?.progress ?: 0.0)).roundToInt()) else 0
            setProgress(tx, habitId, h.goal, addMinutes = add)
        }
    }

    fun increment(tx: Tx, habitId: String, delta: Double) {
        val e = entry(tx.s, tx.today, habitId)
        setProgress(tx, habitId, (e?.progress ?: 0.0) + delta)
    }

    /** One tap on a counter: adds the habit's own step. */
    fun tapCounter(tx: Tx, habitId: String) {
        val h = habit(tx.s, habitId) ?: return
        increment(tx, habitId, h.tapStep)
    }

    fun addMinutes(tx: Tx, habitId: String, minutes: Int) {
        val e = entry(tx.s, tx.today, habitId)
        setProgress(tx, habitId, (e?.progress ?: 0.0) + minutes, addMinutes = minutes)
    }

    // ------------------------------------------------------------ focus timer

    fun startTimer(tx: Tx, habitId: String, nowMs: Long) {
        val t = tx.s.timer
        tx.s = tx.s.copy(
            timer = if (t != null && t.habitId == habitId) {
                if (t.running) t else t.copy(startedAt = nowMs, running = true)
            } else {
                ActiveTimer(habitId, startedAt = nowMs, running = true, startMinute = tx.now.minute)
            },
        )
    }

    fun pauseTimer(tx: Tx, nowMs: Long) {
        val t = tx.s.timer ?: return
        if (!t.running) return
        tx.s = tx.s.copy(timer = t.copy(accumulatedMs = t.elapsedMs(nowMs), running = false))
    }

    fun cancelTimer(tx: Tx) {
        tx.s = tx.s.copy(timer = null)
    }

    /** Milliseconds of focus still needed today for the timer's habit; <= 0 when the goal is reached. */
    fun timerRemainingMs(s: AppState, today: Long, nowMs: Long): Long {
        val t = s.timer ?: return 0
        val h = habit(s, t.habitId) ?: return 0
        val left = max(0.0, h.goal - (entry(s, today, h.id)?.progress ?: 0.0))
        return (left * 60_000L).roundToLong() - t.elapsedMs(nowMs)
    }

    /** Ends the timer and credits whole minutes. With [capToGoal] minutes beyond today's goal are dropped. */
    fun finishTimer(tx: Tx, nowMs: Long, capToGoal: Boolean): Int {
        val t = tx.s.timer ?: return 0
        tx.s = tx.s.copy(timer = null)
        val h = habit(tx.s, t.habitId) ?: return 0
        val progress = entry(tx.s, tx.today, h.id)?.progress ?: 0.0
        val left = ceil(max(0.0, h.goal - progress)).toInt()
        var minutes = (t.elapsedMs(nowMs) / 60_000L).toInt()
        if (capToGoal && left > 0) minutes = min(minutes, left)
        if (minutes <= 0) return 0
        tx.s = tx.s.copy(sessions = tx.s.sessions + FocusSession(tx.today, h.id, minutes, t.startMinute))
        if (minutes >= 90) tx.extra += "marathon"
        setProgress(tx, h.id, progress + minutes, addMinutes = minutes)
        return minutes
    }

    // ------------------------------------------------------------ habits

    fun saveHabit(tx: Tx, h: Habit) {
        val s = tx.s
        tx.s = if (s.habits.any { it.id == h.id }) {
            s.copy(habits = s.habits.map { if (it.id == h.id) h.copy(createdDay = it.createdDay) else it })
        } else {
            s.copy(habits = s.habits + h.copy(createdDay = tx.today), habitsCreated = s.habitsCreated + 1)
        }
        updateBoss(tx)
    }

    fun setArchived(tx: Tx, id: String, archived: Boolean) {
        tx.s = tx.s.copy(habits = tx.s.habits.map { if (it.id == id) it.copy(archived = archived) else it })
        if (archived && tx.s.timer?.habitId == id) tx.s = tx.s.copy(timer = null)
    }

    fun deleteHabit(tx: Tx, id: String) {
        tx.s = tx.s.copy(habits = tx.s.habits.filter { it.id != id })
        if (tx.s.timer?.habitId == id) tx.s = tx.s.copy(timer = null)
    }

    // ------------------------------------------------------------ streak tools

    fun takeDayOff(tx: Tx): Boolean {
        val s = tx.s
        val v = dayView(s, tx.today)
        val msg = when {
            s.freezes <= 0 -> tr("Немає заморозок. Їх можна купити в магазині", "Нет заморозок. Их можно купить в магазине", "No freezes left. You can buy them in the shop")
            tx.today in s.manualFreezeDays -> tr("Сьогодні вже вихідний", "Сегодня уже выходной", "Today is already a day off")
            v.goalMet -> tr("Ціль дня вже виконано, стрік у безпеці", "Цель дня уже выполнена, стрик в безопасности", "Today's goal is already done, your streak is safe")
            v.scheduled == 0 -> tr("Сьогодні й так немає задач", "Сегодня и так нет задач", "There are no tasks today anyway")
            else -> null
        }
        if (msg != null) {
            tx.events += UiEvent.Toast(msg, "🧊")
            return false
        }
        tx.s = s.copy(freezes = s.freezes - 1, manualFreezeDays = s.manualFreezeDays + tx.today)
        tx.events += UiEvent.Toast(tr("Вихідний узято. Стрік заморожено до завтра", "Выходной взят. Стрик заморожен до завтра", "Day off taken. Your streak is frozen until tomorrow"), "🧊")
        return true
    }

    fun restoreStreak(tx: Tx): Boolean {
        val s = tx.s
        if (!canRestore(s, tx.today)) return false
        val cost = restoreCost(s.lostStreak)
        if (s.coins < cost) {
            tx.events += UiEvent.Toast(tr("Не вистачає іскор: потрібно ${formatNum(cost)} ✦", "Не хватает искр: нужно ${formatNum(cost)} ✦", "Not enough sparks: you need ${formatNum(cost)} ✦"), "😕")
            return false
        }
        val rec = s.records[s.lostStreakDay] ?: return false
        val restored = s.lostStreak
        tx.s = s.copy(
            coins = s.coins - cost,
            records = s.records + (s.lostStreakDay to rec.copy(status = DayStatus.FROZEN)),
            lostStreak = 0, lostStreakDay = -1, maxLostStreak = s.maxLostPrev,
            lastMilestone = max(s.lastMilestone, s.lostMilestone),
        )
        tx.events += UiEvent.Toast(tr("Стрік відновлено: ", "Стрик восстановлен: ", "Streak restored: ") + daysText(restored), "🔥")
        tx.events += UiEvent.Confetti()
        return true
    }

    fun dismissLost(tx: Tx) {
        tx.s = tx.s.copy(lostStreak = 0)
    }

    // ------------------------------------------------------------ challenges

    fun generateChallenges(s: AppState, day: Long): List<String> {
        val sch = scheduled(s, day)
        val hasTimer = activeHabits(s).any { it.type == HabitType.TIMER }
        val pool = Challenges.all.filter { (!it.needsTimer || hasTimer) && sch.size >= it.minScheduled }
        return pool.shuffled(Random(day * 7919 + 17)).take(3).map { it.kind }
    }

    /** Current and target progress of a challenge today. */
    fun challengeProgress(s: AppState, day: Long, kind: String): Pair<Int, Int> {
        val entries = s.logs[day].orEmpty().values
        val done = entries.filter { it.done }
        val count = done.size
        val minutes = entries.sumOf { it.minutes }
        val v = dayView(s, day)
        return when (kind) {
            "first" -> min(count, 1) to 1
            "three" -> min(count, 3) to 3
            "noon" -> (if (done.any { it.doneAt in 0 until 720 }) 1 else 0) to 1
            "two15" -> min(done.count { it.doneAt in 0 until 900 }, 2) to 2
            "focus30" -> min(minutes, 30) to 30
            "focus60" -> min(minutes, 60) to 60
            "session25" -> min(s.sessions.filter { it.day == day }.maxOfOrNull { it.minutes } ?: 0, 25) to 25
            "all" -> min(v.done, v.scheduled) to max(1, v.scheduled)
            "evening" -> (if (done.any { it.doneAt >= 1080 }) 1 else 0) to 1
            "goal" -> min(v.done, v.required) to max(1, v.required)
            else -> 0 to 1
        }
    }

    fun claimChallenge(tx: Tx, index: Int): Boolean {
        val s = tx.s
        if (s.challengeDay != tx.today || index in s.claimedChallenges) return false
        val kind = s.challengeKinds.getOrNull(index) ?: return false
        val def = Challenges.get(kind) ?: return false
        val (cur, target) = challengeProgress(s, tx.today, kind)
        if (cur < target) return false
        tx.s = s.copy(
            coins = s.coins + def.reward, totalEarned = s.totalEarned + def.reward, xp = s.xp + def.reward,
            claimedChallenges = s.claimedChallenges + index, challengesCompleted = s.challengesCompleted + 1,
        )
        tx.events += UiEvent.Toast(tr("Випробування «${def.title}» пройдено! +${def.reward} ✦", "Испытание «${def.title}» пройдено! +${def.reward} ✦", "Challenge “${def.title}” complete! +${def.reward} ✦"), def.emoji)
        tx.events += UiEvent.Confetti()
        return true
    }

    // ------------------------------------------------------------ shop

    fun buy(tx: Tx, itemId: String): Boolean {
        val item = Shop.get(itemId) ?: return false
        var s = tx.s
        if (item.requires != null) return false
        if (item.kind != ItemKind.CONSUMABLE && itemId in s.owned) {
            equip(tx, itemId)
            return true
        }
        when (itemId) {
            Shop.FREEZE -> if (s.freezes >= Shop.MAX_FREEZES) {
                tx.events += UiEvent.Toast(tr("Більше ${Shop.MAX_FREEZES} заморозок не вмістити", "Больше ${Shop.MAX_FREEZES} заморозок не унести", "You can't hold more than ${Shop.MAX_FREEZES} freezes"), "🧊")
                return false
            }
            Shop.BOOST -> if (s.boostDay == tx.today) {
                tx.events += UiEvent.Toast(tr("Буст уже працює сьогодні", "Буст уже работает сегодня", "The boost is already on today"), "⚡")
                return false
            }
        }
        if (s.coins < item.price) {
            tx.events += UiEvent.Toast(tr("Не вистачає ${formatNum(item.price - s.coins)} ✦", "Не хватает ${formatNum(item.price - s.coins)} ✦", "You need ${formatNum(item.price - s.coins)} ✦ more"), "😕")
            return false
        }
        s = s.copy(coins = s.coins - item.price, purchases = s.purchases + 1)
        tx.s = s
        when (item.kind) {
            ItemKind.CONSUMABLE -> when (itemId) {
                Shop.FREEZE -> {
                    tx.s = tx.s.copy(freezes = tx.s.freezes + 1)
                    tx.events += UiEvent.Toast(tr("Заморозок у запасі: ${tx.s.freezes} з ${Shop.MAX_FREEZES}", "Заморозок в запасе: ${tx.s.freezes} из ${Shop.MAX_FREEZES}", "Freezes in stock: ${tx.s.freezes} of ${Shop.MAX_FREEZES}"), "🧊")
                }
                Shop.BOOST -> {
                    tx.s = tx.s.copy(boostDay = tx.today)
                    tx.events += UiEvent.Toast(tr("Буст ×2 діє до півночі!", "Буст ×2 активен до полуночи!", "Boost ×2 is on until midnight!"), "⚡")
                }
                Shop.CHEST -> openChest(tx)
            }
            else -> {
                tx.s = tx.s.copy(owned = tx.s.owned + itemId)
                equip(tx, itemId)
                tx.events += UiEvent.Toast(tr("«${item.name}» тепер твоє!", "«${item.name}» теперь твоё!", "“${item.name}” is yours now!"), item.emoji)
            }
        }
        tx.events += UiEvent.Confetti()
        return true
    }

    fun equip(tx: Tx, itemId: String) {
        val item = Shop.get(itemId) ?: return
        if (itemId !in tx.s.owned) return
        val e = tx.s.equipped
        val ne = when (item.kind) {
            ItemKind.THEME -> e.copy(theme = itemId)
            ItemKind.BACKGROUND -> e.copy(background = itemId)
            ItemKind.ACCESSORY -> when (item.slot) {
                Slot.HEAD -> e.copy(head = if (e.head == itemId) null else itemId)
                Slot.FACE -> e.copy(face = if (e.face == itemId) null else itemId)
                Slot.NECK -> e.copy(neck = if (e.neck == itemId) null else itemId)
                null -> e
            }
            ItemKind.CONSUMABLE -> e
        }
        tx.s = tx.s.copy(equipped = ne)
    }

    private fun openChest(tx: Tx) {
        val r = tx.rnd.nextInt(100)
        var s = tx.s
        val event: UiEvent.ChestOpened
        fun coins(n: Int): UiEvent.ChestOpened {
            s = s.copy(coins = s.coins + n, totalEarned = s.totalEarned + n)
            return UiEvent.ChestOpened("✦", "${formatNum(n)} " + pl(n, "іскра|іскри|іскор", "искра|искры|искр", "spark|sparks"), false)
        }
        val unowned = Shop.accessories.filter { it.requires == null && it.id !in s.owned }
        event = when {
            r < 50 -> coins(100 + tx.rnd.nextInt(11) * 10)
            r < 75 -> coins(250 + tx.rnd.nextInt(16) * 10)
            r < 85 -> if (s.freezes < Shop.MAX_FREEZES) {
                s = s.copy(freezes = s.freezes + 1)
                UiEvent.ChestOpened("🧊", tr("Заморозка стріку", "Заморозка стрика", "Streak freeze"), false)
            } else coins(300)
            r < 95 -> if (unowned.isNotEmpty()) {
                val item = unowned[tx.rnd.nextInt(unowned.size)]
                s = s.copy(owned = s.owned + item.id)
                UiEvent.ChestOpened(item.emoji, tr("Аксесуар «${item.name}»", "Аксессуар «${item.name}»", "Accessory “${item.name}”"), false)
            } else coins(500)
            else -> {
                tx.extra += "lucky"
                s = s.copy(coins = s.coins + 1000, totalEarned = s.totalEarned + 1000)
                UiEvent.ChestOpened("💰", tr("ДЖЕКПОТ: 1 000 іскор", "ДЖЕКПОТ: 1 000 искр", "JACKPOT: 1 000 sparks"), true)
            }
        }
        tx.s = s
        tx.events += event
    }

    fun tapMascot(tx: Tx) {
        tx.s = tx.s.copy(mascotTaps = tx.s.mascotTaps + 1)
    }

    fun completeOnboarding(tx: Tx, name: String, templates: List<Template>, ids: List<String>) {
        val habits = templates.mapIndexed { i, t ->
            Habit(
                id = ids[i], name = t.name, emoji = t.emoji, colorIndex = t.color, type = t.type,
                target = t.target, unit = t.unit, step = t.step, category = t.category, createdDay = tx.today,
            )
        }
        tx.s = tx.s.copy(
            onboarded = true, name = name.trim(), installDay = tx.today, processedUpTo = tx.today - 1,
            habits = habits, habitsCreated = habits.size, coins = 100, freezes = 1,
        )
        process(tx)
    }

    // ------------------------------------------------------------ weekly boss

    fun weekStart(day: Long): Long = day - dow(day)

    fun bossDamage(h: Habit): Int = when (h.type) {
        HabitType.TIMER -> 10 + min(30, h.goalMinutes / 4)
        else -> 10
    }

    /** Damage the planned tasks from [from] to the end of the week would deal. */
    fun expectedDamage(s: AppState, from: Long, weekStart: Long): Int {
        var total = 0
        for (d in max(from, weekStart)..weekStart + 6) total += scheduled(s, d).sumOf { bossDamage(it) }
        return total
    }

    fun bossReward(maxHp: Int): Int = min(600, 150 + maxHp / 2)

    fun bossHp(expected: Int): Int = if (expected <= 0) 0 else max(40, (expected * 0.75f).roundToInt())

    /** Starts a new boss on a new week, lets the old one escape, wakes a boss that had no tasks to fight. */
    fun updateBoss(tx: Tx) {
        val s = tx.s
        if (!s.onboarded) return
        val ws = weekStart(tx.today)
        val b = s.boss
        if (b == null || b.weekStart != ws) {
            if (b != null && b.maxHp > 0 && !b.defeated) {
                val boss = Bosses.of(b.index)
                val pct = (b.hpFraction * 100).roundToInt()
                tx.events += UiEvent.Toast(
                    tr(
                        "${boss.name} тікає з $pct% здоров’я. Новий тиждень — новий ворог!",
                        "${boss.name} сбегает с $pct% здоровья. Новая неделя — новый враг!",
                        "${boss.name} escapes with $pct% health. New week, new enemy!",
                    ),
                    boss.emoji,
                )
            }
            val index = ((ws / 7) % Bosses.all.size).toInt()
            val hp = bossHp(expectedDamage(s, tx.today, ws))
            tx.s = s.copy(boss = BossState(ws, index, maxHp = hp))
            if (b != null && hp > 0) tx.events += UiEvent.BossAppeared(index, hp)
        } else if (b.maxHp == 0 && !b.defeated) {
            val hp = bossHp(expectedDamage(s, tx.today, ws))
            if (hp > 0) tx.s = s.copy(boss = b.copy(maxHp = hp))
        }
    }

    private fun hitBoss(tx: Tx, state: AppState, dmg: Int, crit: Boolean): AppState {
        var s = state
        val b = s.boss ?: return s
        if (b.defeated || b.maxHp <= 0 || b.weekStart != weekStart(tx.today)) return s
        val nb = b.copy(damage = b.damage + dmg, lastHit = dmg, lastCrit = crit, hits = b.hits + 1)
        s = s.copy(boss = nb)
        if (nb.damage >= nb.maxHp) {
            val coins = bossReward(nb.maxHp)
            val early = dow(tx.today) <= 2
            s = s.copy(
                boss = nb.copy(defeated = true, defeatedDay = tx.today),
                bossesDefeated = s.bossesDefeated + 1,
                coins = s.coins + coins, totalEarned = s.totalEarned + coins, xp = s.xp + 120,
            )
            if (early) tx.extra += "blitz"
            tx.events += UiEvent.BossDefeated(nb.index, coins, early)
        }
        return s
    }

    // ------------------------------------------------------------ streak milestones

    /** Rewards the highest streak milestone reached in the current run. Returns true if one was reached now. */
    fun checkMilestone(tx: Tx): Boolean {
        val s = tx.s
        val cur = currentStreak(s, tx.today)
        val m = Milestones.all.lastOrNull { it.days in (s.lastMilestone + 1)..cur } ?: return false
        val room = Shop.MAX_FREEZES - s.freezes
        val freezes = min(m.freezes, max(0, room))
        val coins = m.coins + (m.freezes - freezes) * 150
        tx.s = s.copy(
            lastMilestone = m.days, freezes = s.freezes + freezes,
            coins = s.coins + coins, totalEarned = s.totalEarned + coins,
        )
        tx.events += UiEvent.StreakMilestone(m.days, coins, freezes)
        return true
    }

    // ------------------------------------------------------------ mood

    fun mood(s: AppState, now: Now): Mood {
        val v = dayView(s, now.day)
        val night = now.minute >= 23 * 60 || now.minute < 6 * 60
        return when {
            v.goalMet && night -> Mood.SLEEPY
            v.goalMet || v.scheduled == 0 || now.day in s.manualFreezeDays -> Mood.HAPPY
            now.minute < 6 * 60 -> Mood.SLEEPY
            now.minute >= 21 * 60 -> Mood.SAD
            now.minute >= 17 * 60 -> Mood.WORRIED
            else -> Mood.CALM
        }
    }

    // ------------------------------------------------------------ achievements

    fun metric(s: AppState, today: Long, m: Metric): Int = when (m) {
        Metric.BEST_STREAK -> max(s.bestStreak, currentStreak(s, today))
        Metric.COMPLETIONS -> totalCompletions(s)
        Metric.FOCUS_MINUTES -> focusMinutes(s)
        Metric.PERFECT_DAYS -> perfectDays(s, today)
        Metric.LEVEL -> level(s)
        Metric.CHALLENGES -> s.challengesCompleted
        Metric.EARNED -> s.totalEarned
        Metric.HABITS_CREATED -> s.habitsCreated
        Metric.BOSSES -> s.bossesDefeated
    }

    fun checkAchievements(tx: Tx) {
        val today = tx.today
        repeat(2) {
            val s = tx.s
            val ids = mutableListOf<String>()
            for (f in Achievements.families) {
                val value = metric(s, today, f.metric)
                f.thresholds.forEachIndexed { i, t -> if (value >= t) ids += "${f.key}_${i + 1}" }
            }
            if (s.coins >= 2000) ids += "hoarder"
            if (s.freezes >= 5) ids += "ice_age"
            if (s.equipped.accessories.size >= 3) ids += "fashion"
            if (s.purchases >= 10) ids += "shopaholic"
            if (s.mascotTaps >= 50) ids += "tapper"
            if (s.maxLostStreak >= 5 && currentStreak(s, today) >= 7) ids += "phoenix"
            if (perfectRun(s, today) >= 7) ids += "perfectionist"
            val v = dayView(s, today)
            if (dow(today) == 6 && v.perfect && s.records[today - 1]?.perfect == true) ids += "weekend"
            if (s.logs[today].orEmpty().values.count { it.done } >= 6) ids += "juggler"
            if (v.perfect && v.scheduled >= 2 && tx.now.minute < 540) ids += "dawn"
            ids += tx.extra
            ids.forEach { unlock(tx, it) }
        }
    }

    private fun unlock(tx: Tx, id: String) {
        val s = tx.s
        if (id in s.unlocked) return
        val a = Achievements.get(id) ?: return
        val reward = a.tier.coins
        var ns = s.copy(unlocked = s.unlocked + (id to tx.today), coins = s.coins + reward, totalEarned = s.totalEarned + reward)
        tx.events += UiEvent.AchievementUnlocked(id)
        Shop.all.filter { it.requires == id }.forEach {
            ns = ns.copy(owned = ns.owned + it.id)
            tx.events += UiEvent.ItemUnlocked(it.id)
        }
        tx.s = ns
    }

    fun markAchievementsSeen(tx: Tx) {
        tx.s = tx.s.copy(seenAchievements = tx.s.unlocked.keys)
    }

    // ------------------------------------------------------------ statistics

    fun totalCompletions(s: AppState): Int = s.logs.values.sumOf { day -> day.values.count { it.done } }

    fun focusMinutes(s: AppState): Int = s.logs.values.sumOf { day -> day.values.sumOf { it.minutes } }

    fun perfectDays(s: AppState, today: Long): Int =
        s.records.values.count { it.perfect } + if (dayView(s, today).perfect) 1 else 0

    /** Longest run of perfect days ending today (or yesterday, if today is not perfect yet). */
    fun perfectRun(s: AppState, today: Long): Int {
        var n = if (dayView(s, today).perfect) 1 else 0
        var d = today - 1
        while (s.records[d]?.perfect == true) {
            n++
            d--
        }
        return n
    }

    /** Share of scheduled tasks done over the last [days] days, today included. */
    fun completionRate(s: AppState, today: Long, days: Int = 30): Float {
        var sch = 0
        var done = 0
        for (d in today - days + 1..today) {
            if (d < s.installDay) continue
            if (d == today) {
                val v = dayView(s, d)
                sch += v.scheduled
                done += v.done
            } else {
                val r = s.records[d] ?: continue
                sch += r.scheduled
                done += r.done
            }
        }
        return if (sch == 0) 0f else done.toFloat() / sch
    }

    /** For the heatmap: -1 no data, -2 frozen day, otherwise share of tasks done (0..1). */
    fun heat(s: AppState, day: Long, today: Long): Float {
        if (day > today || day < s.installDay) return -1f
        if (day == today) {
            val v = dayView(s, day)
            if (day in s.manualFreezeDays && !v.goalMet) return -2f
            return if (v.scheduled == 0) (if (s.logs[day].orEmpty().values.any { it.done }) 1f else -1f) else v.done.toFloat() / v.scheduled
        }
        val r = s.records[day] ?: return -1f
        return when (r.status) {
            DayStatus.FROZEN -> -2f
            DayStatus.REST -> -1f
            else -> if (r.scheduled == 0) 0f else r.done.toFloat() / r.scheduled
        }
    }

    fun dayStatus(s: AppState, day: Long, today: Long): DayStatus? {
        if (day == today) {
            val v = dayView(s, day)
            return when {
                v.goalMet -> DayStatus.SUCCESS
                day in s.manualFreezeDays -> DayStatus.FROZEN
                else -> null
            }
        }
        return s.records[day]?.status
    }

    fun habitStreak(s: AppState, h: Habit, today: Long): Int {
        var n = 0
        var d = today
        while (d >= h.createdDay) {
            if (isScheduledIgnoringArchive(h, d)) {
                when {
                    isDone(s, d, h.id) -> n++
                    d == today -> Unit
                    s.records[d]?.status == DayStatus.FROZEN -> Unit
                    else -> return n
                }
            }
            d--
        }
        return n
    }

    fun habitBest(s: AppState, h: Habit, today: Long): Int {
        var best = 0
        var run = 0
        var d = h.createdDay
        while (d <= today) {
            if (isScheduledIgnoringArchive(h, d)) {
                when {
                    isDone(s, d, h.id) -> { run++; best = max(best, run) }
                    d == today -> Unit
                    s.records[d]?.status == DayStatus.FROZEN -> Unit
                    else -> run = 0
                }
            }
            d++
        }
        return best
    }

    fun habitTotal(s: AppState, id: String): Int = s.logs.values.count { it[id]?.done == true }

    fun habitRate(s: AppState, h: Habit, today: Long, days: Int = 30): Float {
        var sch = 0
        var done = 0
        for (d in max(h.createdDay, today - days + 1)..today) {
            if (!isScheduledIgnoringArchive(h, d)) continue
            if (d == today && !isDone(s, d, h.id)) continue
            sch++
            if (isDone(s, d, h.id)) done++
        }
        return if (sch == 0) 0f else done.toFloat() / sch
    }

    private fun isScheduledIgnoringArchive(h: Habit, day: Long): Boolean =
        h.createdDay <= day && ((h.days shr dow(day)) and 1) == 1

    /** Tasks done per day for the 7 days ending today. */
    fun weekCompletions(s: AppState, today: Long): List<Int> =
        (6 downTo 0).map { back -> s.logs[today - back].orEmpty().values.count { it.done } }

    fun weekMinutes(s: AppState, today: Long): List<Int> =
        (6 downTo 0).map { back -> s.logs[today - back].orEmpty().values.sumOf { it.minutes } }

    /** Completions per category over the last [days] days. */
    fun categoryStats(s: AppState, today: Long, days: Int = 30): Map<Category, Int> {
        val cat = s.habits.associate { it.id to it.category }
        val out = mutableMapOf<Category, Int>()
        for (d in today - days + 1..today) {
            s.logs[d]?.forEach { (id, e) ->
                if (e.done) {
                    val c = cat[id] ?: Category.OTHER
                    out[c] = (out[c] ?: 0) + 1
                }
            }
        }
        return out
    }
}
