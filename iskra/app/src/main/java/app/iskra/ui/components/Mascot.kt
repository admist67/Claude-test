package app.iskra.ui.components

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.pointerInput
import app.iskra.data.Mood
import kotlinx.coroutines.launch
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

private class FlameColors(val top: Color, val mid: Color, val bottom: Color, val core: Color, val glow: Color) {
    /** Washes the colours out towards grey: a worried or sad flame burns duller. */
    fun dull(f: Float): FlameColors = if (f <= 0f) this else FlameColors(top.dull(f), mid.dull(f), bottom.dull(f), core.dull(f), glow.dull(f))
    fun brighter(): FlameColors = FlameColors(top, mid, bottom, core, glow.copy(alpha = (glow.alpha * 1.7f).coerceAtMost(1f)))
}

private fun Color.dull(f: Float): Color {
    val l = 0.299f * red + 0.587f * green + 0.114f * blue
    return lerp(this, Color(l, l, l, alpha), f)
}

private fun flameColors(stage: Int): FlameColors = when (stage) {
    0 -> FlameColors(Color(0xFF8E7F78), Color(0xFF6E5E58), Color(0xFF4A3D39), Color(0xFFFF8A4C), Color(0x33FF8A4C))
    1 -> FlameColors(Color(0xFFFFE07A), Color(0xFFFFA53D), Color(0xFFFF6A3D), Color(0xFFFFF3C4), Color(0x66FFA53D))
    2 -> FlameColors(Color(0xFFFFD25E), Color(0xFFFF8A2B), Color(0xFFFF4D3D), Color(0xFFFFE8A8), Color(0x77FF8A2B))
    3 -> FlameColors(Color(0xFFFFC44D), Color(0xFFFF6B2B), Color(0xFFE8364F), Color(0xFFFFE08A), Color(0x88FF6B2B))
    4 -> FlameColors(Color(0xFFC8F6FF), Color(0xFF4FB8FF), Color(0xFF3D5BFF), Color(0xFFEAFBFF), Color(0x884FB8FF))
    else -> FlameColors(Color(0xFFFFD6FF), Color(0xFFB86BFF), Color(0xFF5B3DFF), Color(0xFFFFF0FF), Color(0x99B86BFF))
}

private fun stageScale(stage: Int): Float = when (stage) {
    0 -> 0.80f
    1 -> 0.84f
    2 -> 0.90f
    3 -> 0.96f
    else -> 1f
}

/**
 * Iskorka, the flame mascot. Grows and changes colour with the streak stage and wears accessories.
 * Drawn entirely on a canvas so it stays crisp at any size.
 */
@Composable
fun Mascot(
    stage: Int,
    accessories: List<String>,
    modifier: Modifier = Modifier,
    animate: Boolean = true,
    mood: Mood = Mood.CALM,
    onTap: (() -> Unit)? = null,
) {
    val inf = rememberInfiniteTransition(label = "mascot")
    val period = when {
        stage == 0 || mood == Mood.SLEEPY -> 4200
        mood == Mood.SAD -> 3600
        mood == Mood.HAPPY -> 1700
        else -> 2200
    }
    val t by inf.animateFloat(
        0f, (2 * PI).toFloat(),
        infiniteRepeatable(tween(period, easing = LinearEasing)),
        label = "t",
    )
    val blinkT by inf.animateFloat(0f, 1f, infiniteRepeatable(tween(4200, easing = LinearEasing)), label = "blink")
    val blink = when {
        blinkT < 0.92f -> 1f
        blinkT < 0.95f -> 1f - (blinkT - 0.92f) / 0.03f * 0.9f
        blinkT < 0.98f -> 0.1f + (blinkT - 0.95f) / 0.03f * 0.9f
        else -> 1f
    }
    val bob by inf.animateFloat(0f, 1f, infiniteRepeatable(tween(1800), RepeatMode.Reverse), label = "bob")
    val squash = remember { Animatable(1f) }
    val scope = rememberCoroutineScope()
    val phase = if (animate) t else 0f

    Canvas(
        modifier
            .graphicsLayer {
                scaleX = 2f - squash.value
                scaleY = squash.value
                transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.5f, 0.95f)
            }
            .then(
                if (onTap != null) {
                    Modifier.pointerInput(Unit) {
                        detectTapGestures {
                            onTap()
                            scope.launch {
                                squash.snapTo(0.82f)
                                squash.animateTo(1f, spring(dampingRatio = Spring.DampingRatioHighBouncy, stiffness = Spring.StiffnessMedium))
                            }
                        }
                    }
                } else {
                    Modifier
                },
            ),
    ) {
        val lift = if (animate) bob * (if (mood == Mood.HAPPY) 0.03f else 0.015f) else 0f
        drawMascot(stage, accessories, mood, phase, blink, lift)
    }
}

/**
 * Draws Iskorka into the whole draw area. Shared by the animated [Mascot] and the home-screen widget,
 * which renders a still frame into a bitmap. [lift] is a fraction of the size.
 */
fun DrawScope.drawMascot(stage: Int, accessories: List<String>, mood: Mood, phase: Float, blink: Float = 1f, lift: Float = 0f) {
    val u = size.minDimension
    val ox = (size.width - u) / 2
    val oy = (size.height - u) / 2
    val sc = stageScale(stage)
    val base = flameColors(stage)
    val c = when (mood) {
        Mood.HAPPY -> base.brighter()
        Mood.WORRIED -> base.dull(0.22f)
        Mood.SAD -> base.dull(0.45f)
        else -> base
    }
    val droop = if (mood == Mood.SAD) 0.9f else 1f

    // glow
    drawCircle(
        Brush.radialGradient(listOf(c.glow, Color.Transparent), center = Offset(ox + u * 0.5f, oy + u * 0.62f), radius = u * 0.5f),
        radius = u * 0.5f,
        center = Offset(ox + u * 0.5f, oy + u * 0.62f),
    )

    scale(sc, pivot = Offset(ox + u * 0.5f, oy + u * 0.95f)) {
        val p = P(ox, oy - lift * u, u)
        if (stage >= 5) drawSparkles(p, phase)
        if ("halo" in accessories) drawHalo(p, phase)
        drawBody(p, c, phase, stage, droop)
        drawFace(p, stage, blink, accessories, mood, phase)
        accessories.forEach { drawAccessory(p, it, phase) }
        if (mood == Mood.SLEEPY) drawSnore(p, phase)
    }
}

/** A still frame of the mascot as a bitmap, for places without Compose such as the home-screen widget. */
fun mascotBitmap(stage: Int, accessories: List<String>, mood: Mood, px: Int): android.graphics.Bitmap {
    val image = ImageBitmap(px, px)
    val canvas = androidx.compose.ui.graphics.Canvas(image)
    CanvasDrawScope().draw(Density(1f), LayoutDirection.Ltr, canvas, Size(px.toFloat(), px.toFloat())) {
        drawMascot(stage, accessories, mood, phase = 0.6f)
    }
    return image.asAndroidBitmap()
}

/** Maps unit coordinates (0..1) of the mascot box to canvas pixels. */
private class P(val ox: Float, val oy: Float, val u: Float) {
    fun o(x: Float, y: Float) = Offset(ox + x * u, oy + y * u)
    fun x(v: Float) = ox + v * u
    fun y(v: Float) = oy + v * u
    fun d(v: Float) = v * u
    fun sz(w: Float, h: Float) = Size(w * u, h * u)
}

private fun flamePath(p: P, phase: Float, inset: Float = 0f, scaleY: Float = 1f, top: Float = 0.12f): Path {
    val sway = sin(phase) * 0.035f
    val tipY = top + sin(phase * 2) * 0.015f + inset * 0.9f
    val w1 = sin(phase + 1.3f) * 0.012f
    val w2 = cos(phase + 0.6f) * 0.012f
    fun yy(v: Float) = 0.92f - (0.92f - v) * scaleY
    return Path().apply {
        moveTo(p.x(0.5f), p.y(0.92f - inset * 0.2f))
        cubicTo(p.x(0.80f - inset + w1), p.y(yy(0.92f)), p.x(0.85f - inset + w1), p.y(yy(0.64f)), p.x(0.75f - inset), p.y(yy(0.50f)))
        cubicTo(p.x(0.68f - inset * 0.5f + w2), p.y(yy(0.38f)), p.x(0.60f + sway), p.y(yy(0.30f)), p.x(0.5f + sway * 1.6f), p.y(yy(tipY)))
        cubicTo(p.x(0.42f + sway), p.y(yy(0.28f)), p.x(0.30f + inset * 0.5f - w2), p.y(yy(0.36f)), p.x(0.25f + inset), p.y(yy(0.50f)))
        cubicTo(p.x(0.15f + inset - w1), p.y(yy(0.64f)), p.x(0.20f + inset - w1), p.y(yy(0.92f)), p.x(0.5f), p.y(0.92f - inset * 0.2f))
        close()
    }
}

private fun DrawScope.drawBody(p: P, c: FlameColors, phase: Float, stage: Int, droop: Float) {
    val outer = flamePath(p, phase, scaleY = droop)
    drawPath(outer, Brush.verticalGradient(listOf(c.top, c.mid, c.bottom), startY = p.y(0.1f), endY = p.y(0.92f)))
    val inner = flamePath(p, phase + 0.8f, inset = 0.13f, scaleY = 0.62f, top = 0.2f)
    drawPath(inner, Brush.verticalGradient(listOf(c.core.copy(alpha = if (stage == 0) 0.45f else 0.9f), c.core.copy(alpha = 0.0f)), startY = p.y(0.4f), endY = p.y(0.95f)))
    // soft highlight
    drawOval(Color.White.copy(alpha = 0.18f), topLeft = p.o(0.31f, 0.52f), size = p.sz(0.08f, 0.14f))
}

private fun DrawScope.drawFace(p: P, stage: Int, blink: Float, acc: List<String>, mood: Mood, phase: Float) {
    val eyeColor = Color(0xFF2A1A12)
    if ("blush" in acc) {
        drawOval(Color(0xFFFF6FA0).copy(alpha = 0.55f), topLeft = p.o(0.31f, 0.68f), size = p.sz(0.09f, 0.05f))
        drawOval(Color(0xFFFF6FA0).copy(alpha = 0.55f), topLeft = p.o(0.60f, 0.68f), size = p.sz(0.09f, 0.05f))
    }
    if ("mask" in acc) {
        val mask = Path().apply {
            moveTo(p.x(0.24f), p.y(0.60f))
            quadraticTo(p.x(0.5f), p.y(0.54f), p.x(0.76f), p.y(0.60f))
            lineTo(p.x(0.74f), p.y(0.68f))
            quadraticTo(p.x(0.5f), p.y(0.64f), p.x(0.26f), p.y(0.68f))
            close()
        }
        drawPath(mask, Color(0xFFE53950))
    }
    val line = Stroke(p.d(0.018f), cap = StrokeCap.Round)
    val closed = mood == Mood.SLEEPY || (stage == 0 && mood == Mood.CALM)
    when {
        closed -> {
            // closed, drowsy eyes
            drawArc(eyeColor, 20f, 140f, false, topLeft = p.o(0.36f, 0.58f), size = p.sz(0.09f, 0.06f), style = line)
            drawArc(eyeColor, 20f, 140f, false, topLeft = p.o(0.55f, 0.58f), size = p.sz(0.09f, 0.06f), style = line)
        }
        mood == Mood.HAPPY -> {
            // ^ ^ smiling eyes
            drawArc(eyeColor, 200f, 140f, false, topLeft = p.o(0.36f, 0.60f), size = p.sz(0.10f, 0.07f), style = line)
            drawArc(eyeColor, 200f, 140f, false, topLeft = p.o(0.54f, 0.60f), size = p.sz(0.10f, 0.07f), style = line)
        }
        else -> {
            val eh = (if (mood == Mood.SAD) 0.07f else 0.085f) * blink
            val ew = 0.06f
            listOf(0.41f, 0.59f).forEach { cx ->
                drawOval(eyeColor, topLeft = p.o(cx - ew / 2, 0.63f - eh / 2), size = p.sz(ew, eh))
                if (blink > 0.5f) drawCircle(Color.White, radius = p.d(0.013f), center = p.o(cx + 0.01f, 0.615f))
            }
        }
    }
    if (mood == Mood.WORRIED || mood == Mood.SAD) {
        // brows raised at the inner ends
        val lift = if (mood == Mood.SAD) 0.03f else 0.02f
        val bs = Stroke(p.d(0.014f), cap = StrokeCap.Round)
        drawLine(eyeColor, p.o(0.36f, 0.555f), p.o(0.45f, 0.555f - lift), strokeWidth = bs.width, cap = StrokeCap.Round)
        drawLine(eyeColor, p.o(0.55f, 0.555f - lift), p.o(0.64f, 0.555f), strokeWidth = bs.width, cap = StrokeCap.Round)
    }
    if (mood == Mood.SAD) {
        // a tear that slides down and fades
        val k = ((phase / (2 * PI.toFloat())) * 1.5f) % 1f
        val ty = 0.665f + k * 0.12f
        val tear = Path().apply {
            moveTo(p.x(0.385f), p.y(ty - 0.03f))
            cubicTo(p.x(0.405f), p.y(ty), p.x(0.405f), p.y(ty + 0.02f), p.x(0.385f), p.y(ty + 0.02f))
            cubicTo(p.x(0.365f), p.y(ty + 0.02f), p.x(0.365f), p.y(ty), p.x(0.385f), p.y(ty - 0.03f))
            close()
        }
        drawPath(tear, Color(0xFF8FD3FF).copy(alpha = 0.9f * (1f - k)))
    }
    // mouth
    val ms = Stroke(p.d(0.016f), cap = StrokeCap.Round)
    when {
        mood == Mood.HAPPY -> {
            drawArc(eyeColor, 0f, 180f, true, topLeft = p.o(0.445f, 0.655f), size = p.sz(0.11f, 0.08f))
            drawOval(Color(0xFFFF7A8A), topLeft = p.o(0.475f, 0.70f), size = p.sz(0.05f, 0.025f))
        }
        mood == Mood.SAD -> drawArc(eyeColor, 200f, 140f, false, topLeft = p.o(0.455f, 0.69f), size = p.sz(0.09f, 0.05f), style = ms)
        mood == Mood.WORRIED -> {
            val w = Path().apply {
                moveTo(p.x(0.455f), p.y(0.70f))
                quadraticTo(p.x(0.4775f), p.y(0.685f), p.x(0.50f), p.y(0.70f))
                quadraticTo(p.x(0.5225f), p.y(0.715f), p.x(0.545f), p.y(0.70f))
            }
            drawPath(w, eyeColor, style = ms)
        }
        mood == Mood.SLEEPY -> drawOval(eyeColor, topLeft = p.o(0.48f, 0.68f), size = p.sz(0.04f, 0.035f), style = Stroke(p.d(0.013f)))
        else -> drawArc(
            eyeColor, 20f, 140f, false,
            topLeft = p.o(0.455f, 0.67f), size = p.sz(0.09f, if (stage == 0) 0.03f else 0.055f),
            style = ms,
        )
    }
    if ("glasses" in acc) {
        val st = Stroke(p.d(0.014f))
        val frame = Color(0xFF1E1E28)
        drawCircle(frame, radius = p.d(0.065f), center = p.o(0.41f, 0.625f), style = st)
        drawCircle(frame, radius = p.d(0.065f), center = p.o(0.59f, 0.625f), style = st)
        drawLine(frame, p.o(0.475f, 0.62f), p.o(0.525f, 0.62f), strokeWidth = p.d(0.014f))
        drawCircle(Color.White.copy(alpha = 0.18f), radius = p.d(0.058f), center = p.o(0.41f, 0.625f))
        drawCircle(Color.White.copy(alpha = 0.18f), radius = p.d(0.058f), center = p.o(0.59f, 0.625f))
    }
    if ("shades" in acc) {
        val dark = Color(0xFF111118)
        drawRoundRect(dark, topLeft = p.o(0.33f, 0.585f), size = p.sz(0.15f, 0.08f), cornerRadius = CornerRadius(p.d(0.03f)))
        drawRoundRect(dark, topLeft = p.o(0.52f, 0.585f), size = p.sz(0.15f, 0.08f), cornerRadius = CornerRadius(p.d(0.03f)))
        drawLine(dark, p.o(0.47f, 0.60f), p.o(0.53f, 0.60f), strokeWidth = p.d(0.016f))
        drawLine(Color.White.copy(alpha = 0.5f), p.o(0.35f, 0.60f), p.o(0.39f, 0.60f), strokeWidth = p.d(0.01f), cap = StrokeCap.Round)
        drawLine(Color.White.copy(alpha = 0.5f), p.o(0.54f, 0.60f), p.o(0.58f, 0.60f), strokeWidth = p.d(0.01f), cap = StrokeCap.Round)
    }
}

/** Little "z" letters drifting up from a sleepy flame. */
private fun DrawScope.drawSnore(p: P, phase: Float) {
    val base = phase / (2 * PI.toFloat())
    for (i in 0 until 3) {
        val k = (base + i / 3f) % 1f
        val sz = 0.035f + k * 0.035f
        val x = 0.68f + k * 0.14f
        val y = 0.42f - k * 0.30f
        val z = Path().apply {
            moveTo(p.x(x), p.y(y))
            lineTo(p.x(x + sz), p.y(y))
            lineTo(p.x(x), p.y(y + sz))
            lineTo(p.x(x + sz), p.y(y + sz))
        }
        val a = if (k < 0.2f) k / 0.2f else 1f - (k - 0.2f) / 0.8f
        drawPath(z, Color.White.copy(alpha = 0.85f * a), style = Stroke(p.d(0.012f), cap = StrokeCap.Round))
    }
}

private fun DrawScope.drawHalo(p: P, phase: Float) {
    val y = 0.035f + sin(phase) * 0.012f
    drawOval(Color(0x55FFE27A), topLeft = p.o(0.32f, y - 0.02f), size = p.sz(0.36f, 0.11f))
    drawOval(Color(0xFFFFD84D), topLeft = p.o(0.35f, y), size = p.sz(0.30f, 0.07f), style = Stroke(p.d(0.022f)))
}

private fun DrawScope.drawSparkles(p: P, phase: Float) {
    for (i in 0 until 6) {
        val a = phase + i * (PI.toFloat() / 3f)
        val r = 0.42f
        val cx = 0.5f + cos(a) * r
        val cy = 0.55f + sin(a) * r * 0.8f
        val s = 0.012f + 0.008f * ((sin(phase * 3 + i) + 1f) / 2f)
        drawCircle(Color.White.copy(alpha = 0.8f), radius = p.d(s), center = p.o(cx, cy))
    }
}

private fun DrawScope.drawAccessory(p: P, id: String, phase: Float) {
    when (id) {
        "cap" -> {
            val red = Color(0xFFE5484D)
            drawArc(red, 180f, 180f, true, topLeft = p.o(0.30f, 0.33f), size = p.sz(0.40f, 0.26f))
            drawRoundRect(Color(0xFFC23439), topLeft = p.o(0.46f, 0.445f), size = p.sz(0.38f, 0.05f), cornerRadius = CornerRadius(p.d(0.025f)))
            drawCircle(Color(0xFFFFFFFF), radius = p.d(0.018f), center = p.o(0.5f, 0.335f))
        }
        "beanie" -> {
            val teal = Color(0xFF2BB5A3)
            drawArc(teal, 180f, 180f, true, topLeft = p.o(0.29f, 0.26f), size = p.sz(0.42f, 0.42f))
            drawRoundRect(Color(0xFF6FE0D0), topLeft = p.o(0.27f, 0.43f), size = p.sz(0.46f, 0.07f), cornerRadius = CornerRadius(p.d(0.03f)))
            for (i in 0..3) drawLine(Color(0xFF239A8B), p.o(0.36f + i * 0.09f, 0.32f), p.o(0.36f + i * 0.09f, 0.43f), strokeWidth = p.d(0.012f))
            drawCircle(Color.White, radius = p.d(0.045f), center = p.o(0.5f, 0.255f))
        }
        "headphones" -> {
            val band = Color(0xFF2B2B36)
            drawArc(band, 190f, 160f, false, topLeft = p.o(0.24f, 0.33f), size = p.sz(0.52f, 0.50f), style = Stroke(p.d(0.035f), cap = StrokeCap.Round))
            drawRoundRect(band, topLeft = p.o(0.19f, 0.52f), size = p.sz(0.09f, 0.15f), cornerRadius = CornerRadius(p.d(0.04f)))
            drawRoundRect(band, topLeft = p.o(0.72f, 0.52f), size = p.sz(0.09f, 0.15f), cornerRadius = CornerRadius(p.d(0.04f)))
            drawRoundRect(Color(0xFFFF5CA8), topLeft = p.o(0.205f, 0.545f), size = p.sz(0.06f, 0.10f), cornerRadius = CornerRadius(p.d(0.03f)))
            drawRoundRect(Color(0xFFFF5CA8), topLeft = p.o(0.735f, 0.545f), size = p.sz(0.06f, 0.10f), cornerRadius = CornerRadius(p.d(0.03f)))
        }
        "tophat" -> {
            val black = Color(0xFF1B1B22)
            drawOval(black, topLeft = p.o(0.28f, 0.40f), size = p.sz(0.44f, 0.08f))
            drawRect(black, topLeft = p.o(0.36f, 0.16f), size = p.sz(0.28f, 0.28f))
            drawOval(Color(0xFF2A2A33), topLeft = p.o(0.36f, 0.14f), size = p.sz(0.28f, 0.05f))
            drawRect(Color(0xFFE5484D), topLeft = p.o(0.36f, 0.37f), size = p.sz(0.28f, 0.045f))
        }
        "horns" -> {
            val red = Color(0xFFD7263D)
            listOf(-1f, 1f).forEach { s ->
                val bx = 0.5f + s * 0.13f
                val path = Path().apply {
                    moveTo(p.x(bx - 0.05f), p.y(0.42f))
                    quadraticTo(p.x(bx + s * 0.02f), p.y(0.36f), p.x(bx + s * 0.08f), p.y(0.25f))
                    quadraticTo(p.x(bx + s * 0.05f), p.y(0.37f), p.x(bx + 0.05f), p.y(0.44f))
                    close()
                }
                drawPath(path, red)
            }
        }
        "crown" -> {
            val gold = Brush.verticalGradient(listOf(Color(0xFFFFE27A), Color(0xFFE9A622)), startY = p.y(0.26f), endY = p.y(0.44f))
            val path = Path().apply {
                moveTo(p.x(0.33f), p.y(0.44f))
                lineTo(p.x(0.31f), p.y(0.29f))
                lineTo(p.x(0.41f), p.y(0.36f))
                lineTo(p.x(0.5f), p.y(0.25f))
                lineTo(p.x(0.59f), p.y(0.36f))
                lineTo(p.x(0.69f), p.y(0.29f))
                lineTo(p.x(0.67f), p.y(0.44f))
                close()
            }
            drawPath(path, gold)
            drawCircle(Color(0xFFE5484D), radius = p.d(0.02f), center = p.o(0.5f, 0.39f))
            drawCircle(Color(0xFF4FB8FF), radius = p.d(0.015f), center = p.o(0.40f, 0.405f))
            drawCircle(Color(0xFF2ED47A), radius = p.d(0.015f), center = p.o(0.60f, 0.405f))
        }
        "laurel" -> {
            val green = Color(0xFF3FAE5A)
            for (side in listOf(-1f, 1f)) {
                for (i in 0 until 5) {
                    val a = (200f + i * 22f) * (PI.toFloat() / 180f)
                    val cx = 0.5f + side * cos(a) * -0.24f
                    val cy = 0.50f + sin(a) * 0.16f
                    rotate(side * (i * 22f - 30f), pivot = p.o(cx, cy)) {
                        drawOval(green, topLeft = p.o(cx - 0.035f, cy - 0.018f), size = p.sz(0.07f, 0.036f))
                    }
                }
            }
        }
        "wizard" -> {
            val purple = Color(0xFF5B3DC8)
            val tip = 0.06f + sin(phase) * 0.01f
            val path = Path().apply {
                moveTo(p.x(0.31f), p.y(0.45f))
                quadraticTo(p.x(0.45f), p.y(0.25f), p.x(0.60f), p.y(tip))
                quadraticTo(p.x(0.58f), p.y(0.28f), p.x(0.69f), p.y(0.45f))
                close()
            }
            drawPath(path, purple)
            drawOval(Color(0xFF4A2FB0), topLeft = p.o(0.25f, 0.42f), size = p.sz(0.50f, 0.07f))
            drawCircle(Color(0xFFFFD84D), radius = p.d(0.016f), center = p.o(0.49f, 0.33f))
            drawCircle(Color(0xFFFFD84D), radius = p.d(0.011f), center = p.o(0.56f, 0.22f))
        }
        "bowtie" -> {
            val c = Color(0xFFE5484D)
            val l = Path().apply { moveTo(p.x(0.5f), p.y(0.83f)); lineTo(p.x(0.40f), p.y(0.78f)); lineTo(p.x(0.40f), p.y(0.88f)); close() }
            val r = Path().apply { moveTo(p.x(0.5f), p.y(0.83f)); lineTo(p.x(0.60f), p.y(0.78f)); lineTo(p.x(0.60f), p.y(0.88f)); close() }
            drawPath(l, c)
            drawPath(r, c)
            drawCircle(Color(0xFFB8323A), radius = p.d(0.022f), center = p.o(0.5f, 0.83f))
        }
        "scarf" -> {
            val c1 = Color(0xFF3D8BFF)
            val c2 = Color(0xFFEAF2FF)
            drawRoundRect(c1, topLeft = p.o(0.25f, 0.78f), size = p.sz(0.50f, 0.075f), cornerRadius = CornerRadius(p.d(0.035f)))
            drawRoundRect(c1, topLeft = p.o(0.56f, 0.82f), size = p.sz(0.08f, 0.15f), cornerRadius = CornerRadius(p.d(0.03f)))
            for (i in 0..3) drawRect(c2, topLeft = p.o(0.30f + i * 0.12f, 0.78f), size = p.sz(0.03f, 0.075f))
            drawRect(c2, topLeft = p.o(0.56f, 0.90f), size = p.sz(0.08f, 0.02f))
        }
        "santa" -> {
            val tipX = 0.74f + sin(phase) * 0.012f
            val hat = Path().apply {
                moveTo(p.x(0.31f), p.y(0.45f))
                cubicTo(p.x(0.33f), p.y(0.30f), p.x(0.42f), p.y(0.18f), p.x(0.54f), p.y(0.17f))
                cubicTo(p.x(0.64f), p.y(0.16f), p.x(0.72f), p.y(0.22f), p.x(tipX), p.y(0.31f))
                cubicTo(p.x(0.69f), p.y(0.27f), p.x(0.64f), p.y(0.28f), p.x(0.62f), p.y(0.32f))
                cubicTo(p.x(0.64f), p.y(0.37f), p.x(0.67f), p.y(0.41f), p.x(0.69f), p.y(0.45f))
                close()
            }
            drawPath(hat, Brush.verticalGradient(listOf(Color(0xFFFF4B55), Color(0xFFC8102E)), startY = p.y(0.16f), endY = p.y(0.45f)))
            drawRoundRect(Color(0xFFF7F7FA), topLeft = p.o(0.27f, 0.41f), size = p.sz(0.46f, 0.08f), cornerRadius = CornerRadius(p.d(0.04f)))
            drawRoundRect(Color(0xFFDCE3EE), topLeft = p.o(0.29f, 0.455f), size = p.sz(0.42f, 0.025f), cornerRadius = CornerRadius(p.d(0.0125f)))
            drawCircle(Color(0xFFF7F7FA), radius = p.d(0.042f), center = p.o(tipX, 0.32f))
        }
        "antlers" -> {
            val brown = Color(0xFF8B5A2B)
            val st = Stroke(p.d(0.032f), cap = StrokeCap.Round)
            listOf(-1f, 1f).forEach { s ->
                val beam = Path().apply {
                    moveTo(p.x(0.5f + s * 0.10f), p.y(0.43f))
                    quadraticTo(p.x(0.5f + s * 0.12f), p.y(0.28f), p.x(0.5f + s * 0.23f), p.y(0.19f))
                }
                drawPath(beam, brown, style = st)
                drawLine(brown, p.o(0.5f + s * 0.14f, 0.31f), p.o(0.5f + s * 0.26f, 0.29f), strokeWidth = st.width, cap = StrokeCap.Round)
                drawLine(brown, p.o(0.5f + s * 0.18f, 0.235f), p.o(0.5f + s * 0.15f, 0.15f), strokeWidth = st.width, cap = StrokeCap.Round)
                // small ear under the antler
                rotate(s * 35f, pivot = p.o(0.5f + s * 0.19f, 0.45f)) {
                    drawOval(Color(0xFFA0703F), topLeft = p.o(0.5f + s * 0.19f - 0.05f, 0.43f), size = p.sz(0.10f, 0.045f))
                }
            }
        }
        "elf" -> {
            val tipX = 0.22f + sin(phase) * 0.012f
            val hat = Path().apply {
                moveTo(p.x(0.31f), p.y(0.45f))
                quadraticTo(p.x(0.36f), p.y(0.24f), p.x(tipX), p.y(0.13f))
                quadraticTo(p.x(0.52f), p.y(0.20f), p.x(0.69f), p.y(0.45f))
                close()
            }
            drawPath(hat, Brush.verticalGradient(listOf(Color(0xFF3FCB6B), Color(0xFF1E8C45)), startY = p.y(0.13f), endY = p.y(0.45f)))
            drawRoundRect(Color(0xFFE5484D), topLeft = p.o(0.27f, 0.41f), size = p.sz(0.46f, 0.075f), cornerRadius = CornerRadius(p.d(0.035f)))
            for (i in 0 until 5) drawCircle(Color.White, radius = p.d(0.012f), center = p.o(0.32f + i * 0.09f, 0.4475f))
            drawCircle(Color(0xFFFFD84D), radius = p.d(0.03f), center = p.o(tipX, 0.13f))
            drawCircle(Color(0xFFB8860B), radius = p.d(0.008f), center = p.o(tipX, 0.14f))
        }
        "xstar" -> {
            val c = p.o(0.5f, 0.17f)
            val pulse = 1f + sin(phase * 2) * 0.05f
            drawCircle(
                Brush.radialGradient(listOf(Color(0x88FFE27A), Color.Transparent), center = c, radius = p.d(0.17f)),
                radius = p.d(0.17f), center = c,
            )
            rotate(sin(phase) * 8f, pivot = c) {
                val star = Path().apply {
                    for (i in 0 until 10) {
                        val a = -PI.toFloat() / 2 + i * PI.toFloat() / 5
                        val r = (if (i % 2 == 0) 0.10f else 0.042f) * pulse
                        val x = c.x + cos(a) * p.d(r)
                        val y = c.y + sin(a) * p.d(r)
                        if (i == 0) moveTo(x, y) else lineTo(x, y)
                    }
                    close()
                }
                drawPath(star, Brush.verticalGradient(listOf(Color(0xFFFFF1A8), Color(0xFFF2B01E)), startY = c.y - p.d(0.1f), endY = c.y + p.d(0.1f)))
                drawPath(star, Color(0xFFD99A0B), style = Stroke(p.d(0.008f)))
            }
        }
        "rudolph" -> {
            val glow = 0.35f + 0.25f * ((sin(phase * 2) + 1f) / 2f)
            val c = p.o(0.5f, 0.655f)
            drawCircle(
                Brush.radialGradient(listOf(Color(0xFFFF3B3B).copy(alpha = glow), Color.Transparent), center = c, radius = p.d(0.08f)),
                radius = p.d(0.08f), center = c,
            )
            drawCircle(Brush.radialGradient(listOf(Color(0xFFFF6B6B), Color(0xFFC8102E)), center = p.o(0.49f, 0.645f), radius = p.d(0.04f)), radius = p.d(0.032f), center = c)
            drawCircle(Color.White.copy(alpha = 0.75f), radius = p.d(0.009f), center = p.o(0.49f, 0.643f))
        }
        "garland" -> {
            val p0 = Offset(0.23f, 0.79f)
            val p1 = Offset(0.35f, 0.89f)
            val p2 = Offset(0.65f, 0.89f)
            val p3 = Offset(0.77f, 0.79f)
            fun at(t: Float): Offset {
                val m = 1f - t
                val x = m * m * m * p0.x + 3 * m * m * t * p1.x + 3 * m * t * t * p2.x + t * t * t * p3.x
                val y = m * m * m * p0.y + 3 * m * m * t * p1.y + 3 * m * t * t * p2.y + t * t * t * p3.y
                return Offset(x, y)
            }
            val wire = Path().apply {
                moveTo(p.x(p0.x), p.y(p0.y))
                cubicTo(p.x(p1.x), p.y(p1.y), p.x(p2.x), p.y(p2.y), p.x(p3.x), p.y(p3.y))
            }
            drawPath(wire, Color(0xFF1F5E33), style = Stroke(p.d(0.012f), cap = StrokeCap.Round))
            val colors = listOf(Color(0xFFFF4B55), Color(0xFFFFD84D), Color(0xFF3FCB6B), Color(0xFF4FB8FF), Color(0xFFFF7AD9), Color(0xFFFFA53D))
            colors.forEachIndexed { i, col ->
                val pt = at(0.08f + i * 0.168f)
                val on = 0.35f + 0.65f * ((sin(phase * 2 + i * 1.9f) + 1f) / 2f)
                val bc = p.o(pt.x, pt.y + 0.022f)
                drawCircle(Brush.radialGradient(listOf(col.copy(alpha = 0.6f * on), Color.Transparent), center = bc, radius = p.d(0.05f)), radius = p.d(0.05f), center = bc)
                drawRect(Color(0xFF2E3B30), topLeft = p.o(pt.x - 0.008f, pt.y - 0.004f), size = p.sz(0.016f, 0.014f))
                drawOval(col.copy(alpha = 0.55f + 0.45f * on), topLeft = p.o(pt.x - 0.017f, pt.y + 0.006f), size = p.sz(0.034f, 0.044f))
            }
        }
        "knit" -> {
            val red = Color(0xFFD7263D)
            val green = Color(0xFF1E8C45)
            drawRoundRect(red, topLeft = p.o(0.25f, 0.78f), size = p.sz(0.50f, 0.08f), cornerRadius = CornerRadius(p.d(0.04f)))
            drawRect(green, topLeft = p.o(0.27f, 0.785f), size = p.sz(0.46f, 0.012f))
            drawRect(green, topLeft = p.o(0.27f, 0.843f), size = p.sz(0.46f, 0.012f))
            for (i in 0 until 6) drawCircle(Color.White, radius = p.d(0.01f), center = p.o(0.31f + i * 0.076f, 0.82f))
            // hanging end with stripes and fringe
            drawRoundRect(red, topLeft = p.o(0.33f, 0.83f), size = p.sz(0.085f, 0.14f), cornerRadius = CornerRadius(p.d(0.025f)))
            drawRect(Color.White, topLeft = p.o(0.33f, 0.88f), size = p.sz(0.085f, 0.016f))
            drawRect(green, topLeft = p.o(0.33f, 0.91f), size = p.sz(0.085f, 0.014f))
            for (i in 0 until 4) drawLine(red, p.o(0.34f + i * 0.022f, 0.965f), p.o(0.34f + i * 0.022f, 0.99f), strokeWidth = p.d(0.008f), cap = StrokeCap.Round)
        }
        "flowers" -> {
            val petals = listOf(Color(0xFFFF8FB8), Color(0xFFFFE27A), Color(0xFFFFFFFF), Color(0xFFC9A7FF), Color(0xFFFF8FB8), Color(0xFFFFE27A))
            for (i in 0 until 5) {
                val lx = 0.34f + i * 0.08f
                val ly = 0.45f - sin(PI.toFloat() * (i + 0.5f) / 6f) * 0.045f
                rotate(-30f + i * 15f, pivot = p.o(lx, ly)) {
                    drawOval(Color(0xFF3FAE5A), topLeft = p.o(lx - 0.025f, ly - 0.01f), size = p.sz(0.05f, 0.02f))
                }
            }
            petals.forEachIndexed { i, col ->
                val cx = 0.30f + i * 0.08f
                val cy = 0.445f - sin(PI.toFloat() * i / 5f) * 0.05f
                for (k in 0 until 5) {
                    val a = k * 2 * PI.toFloat() / 5 + i
                    drawCircle(col, radius = p.d(0.021f), center = p.o(cx + cos(a) * 0.022f, cy + sin(a) * 0.022f))
                }
                drawCircle(Color(0xFFFFB020), radius = p.d(0.014f), center = p.o(cx, cy))
            }
        }
        "eyepatch" -> {
            val dark = Color(0xFF15151C)
            drawLine(dark, p.o(0.26f, 0.53f), p.o(0.76f, 0.66f), strokeWidth = p.d(0.014f), cap = StrokeCap.Round)
            drawOval(dark, topLeft = p.o(0.535f, 0.578f), size = p.sz(0.11f, 0.095f))
            drawOval(Color.White.copy(alpha = 0.12f), topLeft = p.o(0.55f, 0.59f), size = p.sz(0.04f, 0.025f))
        }
        "monocle" -> {
            val gold = Color(0xFFE9A622)
            val chain = Path().apply {
                moveTo(p.x(0.64f), p.y(0.67f))
                quadraticTo(p.x(0.70f), p.y(0.80f), p.x(0.66f), p.y(0.86f))
            }
            drawPath(chain, gold.copy(alpha = 0.85f), style = Stroke(p.d(0.008f), cap = StrokeCap.Round))
            drawCircle(Color.White.copy(alpha = 0.16f), radius = p.d(0.066f), center = p.o(0.59f, 0.625f))
            drawCircle(gold, radius = p.d(0.07f), center = p.o(0.59f, 0.625f), style = Stroke(p.d(0.013f)))
            drawLine(Color.White.copy(alpha = 0.6f), p.o(0.555f, 0.6f), p.o(0.575f, 0.585f), strokeWidth = p.d(0.008f), cap = StrokeCap.Round)
        }
        "medal" -> {
            drawLine(Color(0xFF3D6BFF), p.o(0.42f, 0.76f), p.o(0.5f, 0.86f), strokeWidth = p.d(0.03f))
            drawLine(Color(0xFFE5484D), p.o(0.58f, 0.76f), p.o(0.5f, 0.86f), strokeWidth = p.d(0.03f))
            drawCircle(Brush.radialGradient(listOf(Color(0xFFFFE27A), Color(0xFFE9A622)), center = p.o(0.49f, 0.88f), radius = p.d(0.06f)), radius = p.d(0.052f), center = p.o(0.5f, 0.885f))
            drawCircle(Color(0xFFB8860B), radius = p.d(0.052f), center = p.o(0.5f, 0.885f), style = Stroke(p.d(0.008f)))
        }
    }
}
