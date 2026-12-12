package app.iskra.data

import kotlinx.serialization.Serializable
import java.time.LocalDate
import java.time.LocalDateTime

@Serializable
enum class HabitType { CHECK, TIMER, COUNT }

@Serializable
enum class Category(private val t: L, val emoji: String) {
    SPORT(L("Спорт", "Спорт", "Sport"), "🏃"),
    STUDY(L("Навчання", "Учёба", "Study"), "🎓"),
    HEALTH(L("Здоров’я", "Здоровье", "Health"), "🌿"),
    MIND(L("Розум", "Разум", "Mind"), "🧠"),
    CREATIVE(L("Творчість", "Творчество", "Creativity"), "🎨"),
    WORK(L("Робота", "Работа", "Work"), "💼"),
    OTHER(L("Інше", "Другое", "Other"), "✨"),
    ;

    val title: String get() = t.s
}

@Serializable
enum class StreakRule(private val t: L, private val h: L) {
    ALL(
        L("Усі задачі", "Все задачи", "All tasks"),
        L("Стрік росте, лише якщо виконано всі задачі дня", "Стрик растёт, только если выполнены все задачи дня", "The streak grows only when all of the day's tasks are done"),
    ),
    HALF(
        L("Половина задач", "Половина задач", "Half of the tasks"),
        L("Достатньо виконати хоча б половину задач дня", "Достаточно выполнить хотя бы половину задач дня", "Doing at least half of the day's tasks is enough"),
    ),
    ONE(
        L("Хоча б одна", "Хотя бы одна", "At least one"),
        L("Достатньо однієї виконаної задачі на день", "Достаточно одной выполненной задачи в день", "One completed task a day is enough"),
    ),
    ;

    val title: String get() = t.s
    val hint: String get() = h.s
}

@Serializable
enum class ThemeMode(private val t: L) {
    SYSTEM(L("Як у системі", "Как в системе", "System")),
    DARK(L("Темна", "Тёмная", "Dark")),
    LIGHT(L("Світла", "Светлая", "Light")),
    ;

    val title: String get() = t.s
}

@Serializable
enum class DayStatus { SUCCESS, FROZEN, REST, FAIL }

/** A habit or task the user tracks. [days] is a bitmask: bit 0 = Monday … bit 6 = Sunday. */
@Serializable
data class Habit(
    val id: String,
    val name: String,
    val emoji: String,
    val colorIndex: Int = 0,
    val type: HabitType = HabitType.CHECK,
    val target: Double = 1.0,
    val unit: String = "",
    /** How much one tap adds to a counter: 1, 0.5, 0.1, 2… */
    val step: Double = 1.0,
    val days: Int = ALL_DAYS,
    val reminderMinute: Int? = null,
    val category: Category = Category.OTHER,
    val createdDay: Long = 0,
    val archived: Boolean = false,
) {
    /** Progress needed to complete the habit for a day. Minutes for a timer. */
    val goal: Double get() = when (type) {
        HabitType.CHECK -> 1.0
        HabitType.TIMER -> target.coerceAtLeast(1.0)
        HabitType.COUNT -> target.coerceAtLeast(0.01)
    }

    /** Whole minutes for a timer habit. */
    val goalMinutes: Int get() = goal.toInt().coerceAtLeast(1)

    /** The amount one tap adds to a counter. */
    val tapStep: Double get() = if (step > 0) step else 1.0

    companion object {
        const val ALL_DAYS = 0b1111111
        const val WEEKDAYS = 0b0011111
        const val WEEKEND = 0b1100000
    }
}

/** Progress of one habit on one day. Rewards are remembered so that an undo takes back exactly them. */
@Serializable
data class Entry(
    val progress: Double = 0.0,
    val done: Boolean = false,
    val doneAt: Int = -1,
    val minutes: Int = 0,
    val coins: Int = 0,
    val xp: Int = 0,
    val dmg: Int = 0,
)

/** The boss of one week (Monday to Sunday). Completed tasks deal damage. */
@Serializable
data class BossState(
    val weekStart: Long,
    val index: Int,
    val maxHp: Int = 0,
    val damage: Int = 0,
    val defeated: Boolean = false,
    val defeatedDay: Long = -1,
    val lastHit: Int = 0,
    val lastCrit: Boolean = false,
    val hits: Int = 0,
) {
    val hp: Int get() = (maxHp - damage).coerceAtLeast(0)
    val hpFraction: Float get() = if (maxHp <= 0) 1f else hp.toFloat() / maxHp
}

@Serializable
enum class Mood { HAPPY, CALM, WORRIED, SAD, SLEEPY }

/** The settled outcome of a past day. Recorded once the day is over and never recomputed. */
@Serializable
data class DayRecord(
    val status: DayStatus,
    val scheduled: Int = 0,
    val done: Int = 0,
    val perfect: Boolean = false,
)

@Serializable
data class FocusSession(val day: Long, val habitId: String, val minutes: Int, val startMinute: Int)

@Serializable
data class ActiveTimer(
    val habitId: String,
    val startedAt: Long = 0,
    val accumulatedMs: Long = 0,
    val running: Boolean = false,
    val startMinute: Int = 0,
) {
    fun elapsedMs(nowMs: Long): Long = accumulatedMs + if (running) (nowMs - startedAt).coerceAtLeast(0) else 0
}

@Serializable
data class Settings(
    val themeMode: ThemeMode = ThemeMode.DARK,
    val streakRule: StreakRule = StreakRule.ALL,
    val eveningReminder: Boolean = true,
    val eveningMinute: Int = 20 * 60 + 30,
    val haptics: Boolean = true,
    val habitReminders: Boolean = true,
    val sounds: Boolean = true,
    val language: Lang = Lang.UK,
)

@Serializable
data class Equipped(
    val head: String? = null,
    val face: String? = null,
    val neck: String? = null,
    val theme: String = "violet",
    val background: String = "bg_default",
) {
    val accessories: List<String> get() = listOfNotNull(head, face, neck)
}

@Serializable
data class AppState(
    val version: Int = 1,
    val onboarded: Boolean = false,
    val name: String = "",
    val installDay: Long = 0,
    val habits: List<Habit> = emptyList(),
    val habitsCreated: Int = 0,
    val logs: Map<Long, Map<String, Entry>> = emptyMap(),
    val records: Map<Long, DayRecord> = emptyMap(),
    val sessions: List<FocusSession> = emptyList(),
    val timer: ActiveTimer? = null,
    val coins: Int = 0,
    val totalEarned: Int = 0,
    val xp: Int = 0,
    val freezes: Int = 0,
    val manualFreezeDays: Set<Long> = emptySet(),
    val processedUpTo: Long = -1,
    val bestStreak: Int = 0,
    val lostStreak: Int = 0,
    val lostStreakDay: Long = -1,
    val maxLostStreak: Int = 0,
    val maxLostPrev: Int = 0,
    val levelRewarded: Int = 1,
    val lastDoneDay: Long = -1,
    val perfectBonusDays: Set<Long> = emptySet(),
    val celebratedDays: Set<Long> = emptySet(),
    val unlocked: Map<String, Long> = emptyMap(),
    val seenAchievements: Set<String> = emptySet(),
    val challengeDay: Long = -1,
    val challengeKinds: List<String> = emptyList(),
    val claimedChallenges: Set<Int> = emptySet(),
    val challengesCompleted: Int = 0,
    val owned: Set<String> = setOf("violet", "bg_default"),
    val equipped: Equipped = Equipped(),
    val purchases: Int = 0,
    val boostDay: Long = -1,
    val mascotTaps: Int = 0,
    val boss: BossState? = null,
    val bossesDefeated: Int = 0,
    val lastMilestone: Int = 0,
    val lostMilestone: Int = 0,
    val settings: Settings = Settings(),
)

/** The moment an action happens: local day and minute of the day. */
data class Now(val day: Long, val minute: Int) {
    val date: LocalDate get() = LocalDate.ofEpochDay(day)

    companion object {
        fun current(): Now {
            val t = LocalDateTime.now()
            return Now(t.toLocalDate().toEpochDay(), t.hour * 60 + t.minute)
        }
    }
}

/** Something the UI should show once: a banner, a celebration, a dialog. */
sealed class UiEvent {
    val id: Long = nextId++

    data class AchievementUnlocked(val achievementId: String) : UiEvent()
    data class LevelUp(val level: Int, val coins: Int) : UiEvent()
    data class DayComplete(val streak: Int) : UiEvent()
    data class PerfectDay(val coins: Int) : UiEvent()
    data class FreezesUsed(val count: Int, val streak: Int, val left: Int) : UiEvent()
    data class StreakLost(val streak: Int, val canRestore: Boolean, val cost: Int) : UiEvent()
    data class ItemUnlocked(val itemId: String) : UiEvent()
    data class ChestOpened(val emoji: String, val title: String, val jackpot: Boolean) : UiEvent()
    data class Toast(val text: String, val emoji: String = "✨") : UiEvent()
    data class Confetti(val strong: Boolean = false) : UiEvent()
    data class StreakMilestone(val days: Int, val coins: Int, val freezes: Int) : UiEvent()
    data class BossAppeared(val index: Int, val maxHp: Int) : UiEvent()
    data class BossDefeated(val index: Int, val coins: Int, val early: Boolean) : UiEvent()

    companion object {
        private var nextId = 1L
    }
}
