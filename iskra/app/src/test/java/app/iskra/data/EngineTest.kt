package app.iskra.data

import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import kotlin.random.Random

class EngineTest {
    // 2026-12-07 is a Monday.
    private val monday = LocalDate.of(2026, 12, 7).toEpochDay()

    private fun fresh(rule: StreakRule = StreakRule.ALL): AppState {
        val start = AppState(settings = Settings(streakRule = rule))
        val t = Content.templates
        return Engine.act(start, Now(monday, 600)) {
            Engine.completeOnboarding(it, "Тест", listOf(t[0], t[6]), listOf("gym", "wake"))
        }.s
    }

    private fun AppState.at(day: Long, minute: Int = 600, block: (Tx) -> Unit = {}): Tx =
        Engine.act(this, Now(day, minute), Random(1), block)

    private fun AppState.doAll(day: Long, minute: Int = 600): AppState =
        at(day, minute) { Engine.toggleCheck(it, "gym"); Engine.toggleCheck(it, "wake") }.s

    @Test
    fun completingGivesCoinsAndUndoTakesThemBack() {
        val s0 = fresh()
        val coins0 = s0.coins
        val s1 = s0.at(monday) { Engine.toggleCheck(it, "wake") }.s
        assertEquals(coins0 + 10, s1.coins)
        assertTrue(Engine.isDone(s1, monday, "wake"))
        val s2 = s1.at(monday) { Engine.toggleCheck(it, "wake") }.s
        assertEquals(coins0, s2.coins)
        assertFalse(Engine.isDone(s2, monday, "wake"))
    }

    @Test
    fun streakGrowsAndFreezeSavesIt() {
        var s = fresh()
        s = s.doAll(monday)
        s = s.doAll(monday + 1)
        assertEquals(2, Engine.currentStreak(s, monday + 1))
        // Skip Wednesday entirely; Thursday the app is opened.
        val tx = s.at(monday + 3)
        s = tx.s
        assertEquals(0, s.freezes)
        assertEquals(DayStatus.FROZEN, s.records[monday + 2]?.status)
        assertTrue(tx.events.any { it is UiEvent.FreezesUsed })
        assertEquals(2, Engine.currentStreak(s, monday + 3))
        s = s.doAll(monday + 3)
        assertEquals(3, Engine.currentStreak(s, monday + 3))
    }

    @Test
    fun streakBreaksWithoutFreezeAndCanBeRestoredNextDay() {
        var s = fresh().copy(freezes = 0)
        repeat(5) { s = s.doAll(monday + it) }
        assertEquals(5, Engine.currentStreak(s, monday + 4))
        val tx = s.at(monday + 6) // day monday+5 missed
        s = tx.s
        val lost = tx.events.filterIsInstance<UiEvent.StreakLost>().single()
        assertEquals(5, lost.streak)
        assertTrue(lost.canRestore)
        assertEquals(0, Engine.currentStreak(s, monday + 6))
        s = s.copy(coins = 1000)
        s = s.at(monday + 6) { assertTrue(Engine.restoreStreak(it)) }.s
        assertEquals(5, Engine.currentStreak(s, monday + 6))
        assertEquals(1000 - Engine.restoreCost(5), s.coins)
    }

    @Test
    fun dayOffKeepsStreakAndRefundsIfNotNeeded() {
        var s = fresh()
        s = s.doAll(monday)
        s = s.at(monday + 1) { assertTrue(Engine.takeDayOff(it)) }.s
        assertEquals(0, s.freezes)
        s = s.at(monday + 2).s
        assertEquals(DayStatus.FROZEN, s.records[monday + 1]?.status)
        assertEquals(1, Engine.currentStreak(s, monday + 1 + 1) + 0)
        // Day off taken but goal done anyway: freeze comes back.
        s = s.copy(freezes = 1)
        s = s.at(monday + 2) { Engine.takeDayOff(it) }.s
        s = s.doAll(monday + 2)
        s = s.at(monday + 3).s
        assertEquals(1, s.freezes)
        assertEquals(DayStatus.SUCCESS, s.records[monday + 2]?.status)
    }

    @Test
    fun levelRewardIsPaidOnlyOnce() {
        var s = fresh().copy(xp = 95)
        val tx = s.at(monday) { Engine.toggleCheck(it, "wake") }
        assertTrue(tx.events.any { it is UiEvent.LevelUp })
        s = tx.s
        val afterLevel = s.coins
        s = s.at(monday) { Engine.toggleCheck(it, "wake") }.s
        val again = s.at(monday) { Engine.toggleCheck(it, "wake") }
        assertFalse(again.events.any { it is UiEvent.LevelUp })
        assertEquals(afterLevel, again.s.coins)
    }

    @Test
    fun perfectDayBonusOnceAndDayCompleteCelebratedOnce() {
        var s = fresh()
        val tx = s.at(monday) { Engine.toggleCheck(it, "gym"); Engine.toggleCheck(it, "wake") }
        assertEquals(1, tx.events.count { it is UiEvent.PerfectDay })
        assertEquals(1, tx.events.count { it is UiEvent.DayComplete })
        s = tx.s.at(monday) { Engine.toggleCheck(it, "wake") }.s
        val tx2 = s.at(monday) { Engine.toggleCheck(it, "wake") }
        assertEquals(0, tx2.events.count { it is UiEvent.PerfectDay || it is UiEvent.DayComplete })
    }

    @Test
    fun timerCreditsMinutesCappedToGoal() {
        var s = fresh()
        s = s.at(monday) { Engine.startTimer(it, "gym", 0L) }.s
        s = s.at(monday) { Engine.finishTimer(it, 45 * 60_000L, capToGoal = true) }.s
        assertEquals(30, Engine.entry(s, monday, "gym")?.minutes)
        assertTrue(Engine.isDone(s, monday, "gym"))
        assertEquals(null, s.timer)
    }

    @Test
    fun secretAchievementsUnlock() {
        val s = fresh()
        val tx = s.at(monday, minute = 120) { Engine.toggleCheck(it, "wake") }
        assertTrue("night_owl" in tx.s.unlocked)
        assertTrue("habits_1" in tx.s.unlocked)
        assertTrue("done_1" !in tx.s.unlocked)
    }

    @Test
    fun challengesAreStableAndClaimable() {
        var s = fresh()
        assertEquals(3, s.challengeKinds.size)
        s = s.doAll(monday, minute = 500)
        val tx = s.at(monday, minute = 500) { tx ->
            s.challengeKinds.indices.forEach { Engine.claimChallenge(tx, it) }
        }
        assertTrue(tx.s.challengesCompleted >= 1)
        assertEquals(s.challengeKinds, tx.s.challengeKinds)
    }

    @Test
    fun shopBuysEquipsAndChestWorks() {
        var s = fresh().copy(coins = 5000)
        s = s.at(monday) { assertTrue(Engine.buy(it, "crown")) }.s
        assertEquals("crown", s.equipped.head)
        s = s.at(monday) { Engine.buy(it, "glasses"); Engine.buy(it, "scarf") }.s
        assertTrue("fashion" in s.unlocked)
        repeat(6) { s = s.at(monday) { Engine.buy(it, Shop.FREEZE) }.s }
        assertEquals(Shop.MAX_FREEZES, s.freezes)
        val tx = s.at(monday) { Engine.buy(it, Shop.CHEST) }
        assertTrue(tx.events.any { it is UiEvent.ChestOpened })
    }

    @Test
    fun stateSurvivesJson() {
        val s = fresh().doAll(monday)
        val json = Json { ignoreUnknownKeys = true; encodeDefaults = true }
        val text = json.encodeToString(AppState.serializer(), s)
        assertEquals(s, json.decodeFromString(AppState.serializer(), text))
    }

    @Test
    fun pluralsAndNumbers() {
        assertEquals("дня", plural(3, "день", "дня", "дней"))
        assertEquals("дней", plural(11, "день", "дня", "дней"))
        assertEquals("день", plural(21, "день", "дня", "дней"))
        assertEquals("12 345", formatNum(12345))
    }
}
