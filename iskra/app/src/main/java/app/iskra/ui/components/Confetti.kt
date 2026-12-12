package app.iskra.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.layout.onSizeChanged
import kotlin.math.cos
import kotlin.math.sin
import kotlin.random.Random

private class Particle(
    var x: Float,
    var y: Float,
    var vx: Float,
    var vy: Float,
    var rot: Float,
    val vr: Float,
    val color: Color,
    val w: Float,
    val h: Float,
    var life: Float,
    val round: Boolean,
)

/** Holds confetti pieces; any screen can throw a burst at a point or a rain over the whole screen. */
class ConfettiState {
    private val items = ArrayList<Particle>()
    internal var frame by mutableLongStateOf(0L)
    internal var trigger by mutableIntStateOf(0)
    internal var width = 1080f
    internal var height = 1920f
    var colors: List<Color> = listOf(
        Color(0xFFFF6B6B), Color(0xFFFFC83D), Color(0xFF2ED47A), Color(0xFF4FB8FF), Color(0xFFB86BFF), Color(0xFFFF7AC6),
    )

    fun burst(at: Offset, count: Int = 36, power: Float = 1f) {
        repeat(count) {
            val angle = Random.nextFloat() * (Math.PI * 2).toFloat()
            val speed = (500f + Random.nextFloat() * 900f) * power
            items += Particle(
                x = at.x, y = at.y,
                vx = cos(angle) * speed, vy = sin(angle) * speed - 600f * power,
                rot = Random.nextFloat() * 360f, vr = Random.nextFloat() * 720f - 360f,
                color = colors.random(), w = 10f + Random.nextFloat() * 14f, h = 6f + Random.nextFloat() * 8f,
                life = 1.6f + Random.nextFloat() * 0.8f, round = Random.nextInt(4) == 0,
            )
        }
        trigger++
    }

    fun rain(count: Int = 140) {
        repeat(count) {
            items += Particle(
                x = Random.nextFloat() * width, y = -Random.nextFloat() * height * 0.5f,
                vx = Random.nextFloat() * 160f - 80f, vy = 500f + Random.nextFloat() * 600f,
                rot = Random.nextFloat() * 360f, vr = Random.nextFloat() * 540f - 270f,
                color = colors.random(), w = 12f + Random.nextFloat() * 14f, h = 7f + Random.nextFloat() * 8f,
                life = 3.2f + Random.nextFloat(), round = Random.nextInt(4) == 0,
            )
        }
        trigger++
    }

    internal fun step(dt: Float): Boolean {
        val it = items.iterator()
        while (it.hasNext()) {
            val p = it.next()
            p.vy += 1400f * dt
            p.vx *= (1f - 1.2f * dt)
            p.x += p.vx * dt
            p.y += p.vy * dt
            p.rot += p.vr * dt
            p.life -= dt
            if (p.life <= 0f || p.y > height + 60f) it.remove()
        }
        return items.isNotEmpty()
    }

    internal fun forEach(block: (x: Float, y: Float, rot: Float, color: Color, w: Float, h: Float, alpha: Float, round: Boolean) -> Unit) {
        for (p in items) block(p.x, p.y, p.rot, p.color, p.w, p.h, (p.life / 0.5f).coerceIn(0f, 1f), p.round)
    }
}

val LocalConfetti = staticCompositionLocalOf { ConfettiState() }

@Composable
fun ConfettiLayer(state: ConfettiState, modifier: Modifier = Modifier) {
    LaunchedEffect(state.trigger) {
        var last = 0L
        var alive = true
        while (alive) {
            withFrameNanos { t ->
                val dt = if (last == 0L) 0.016f else ((t - last) / 1e9f).coerceAtMost(0.05f)
                last = t
                alive = state.step(dt)
                state.frame = t
            }
        }
    }
    Canvas(
        modifier
            .fillMaxSize()
            .onSizeChanged { state.width = it.width.toFloat(); state.height = it.height.toFloat() },
    ) {
        @Suppress("UNUSED_EXPRESSION")
        state.frame
        state.forEach { x, y, rot, color, w, h, alpha, round ->
            if (round) {
                drawCircle(color.copy(alpha = alpha), radius = h * 0.7f, center = Offset(x, y))
            } else {
                rotate(rot, pivot = Offset(x, y)) {
                    drawRect(color.copy(alpha = alpha), topLeft = Offset(x - w / 2, y - h / 2), size = Size(w, h))
                }
            }
        }
    }
}
