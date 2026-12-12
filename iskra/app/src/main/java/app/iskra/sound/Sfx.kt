package app.iskra.sound

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import app.iskra.R
import java.util.concurrent.ConcurrentHashMap

/** Short game sounds, preloaded into a SoundPool. Silent when the user turns sounds off. */
object Sfx {
    enum class S(val res: Int, val volume: Float = 1f) {
        DONE(R.raw.sfx_done),
        UNDO(R.raw.sfx_undo, 0.7f),
        TAP(R.raw.sfx_tap, 0.6f),
        POP(R.raw.sfx_pop, 0.7f),
        COIN(R.raw.sfx_coin),
        START(R.raw.sfx_start, 0.8f),
        LEVELUP(R.raw.sfx_levelup),
        STREAK(R.raw.sfx_streak),
        MILESTONE(R.raw.sfx_milestone),
        ACHIEVE(R.raw.sfx_achieve),
        CHEST(R.raw.sfx_chest),
        HIT(R.raw.sfx_hit, 0.9f),
        CRIT(R.raw.sfx_crit),
        BOSS_WIN(R.raw.sfx_boss_win),
        BOSS_APPEAR(R.raw.sfx_boss_appear),
        FREEZE(R.raw.sfx_freeze, 0.8f),
        SAD(R.raw.sfx_sad, 0.8f),
        TIMER_END(R.raw.sfx_timer_end),
    }

    @Volatile var enabled: Boolean = true
    private var pool: SoundPool? = null
    private val ids = IntArray(S.entries.size)
    private val loaded = ConcurrentHashMap.newKeySet<Int>()

    @Synchronized
    fun init(context: Context) {
        if (pool != null) return
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val p = SoundPool.Builder().setMaxStreams(6).setAudioAttributes(attrs).build()
        p.setOnLoadCompleteListener { _, id, status -> if (status == 0) loaded += id }
        S.entries.forEach { ids[it.ordinal] = p.load(context.applicationContext, it.res, 1) }
        pool = p
    }

    /** [rate] shifts the pitch a little (0.5..2), so repeated taps don't sound identical. */
    fun play(s: S, rate: Float = 1f) {
        if (!enabled) return
        val p = pool ?: return
        val id = ids[s.ordinal]
        if (id !in loaded) return
        runCatching { p.play(id, s.volume, s.volume, 1, 0, rate.coerceIn(0.5f, 2f)) }
    }
}
