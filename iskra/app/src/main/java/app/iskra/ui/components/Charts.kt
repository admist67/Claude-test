package app.iskra.ui.components

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.iskra.data.Tier
import app.iskra.ui.theme.T
import app.iskra.ui.theme.pal

/** GitHub-style activity grid: columns are weeks (Mon..Sun rows), newest week on the right. */
@Composable
fun Heatmap(values: List<Float>, weeks: Int, modifier: Modifier = Modifier) {
    val p = pal
    val appear = remember { Animatable(0f) }
    LaunchedEffect(Unit) { appear.animateTo(1f, tween(900, easing = FastOutSlowInEasing)) }
    Canvas(modifier.fillMaxWidth().aspectRatio(weeks / 7f)) {
        val gap = size.width / weeks * 0.18f
        val cell = (size.width - gap * (weeks - 1)) / weeks
        values.forEachIndexed { i, v ->
            val col = i / 7
            val row = i % 7
            val local = ((appear.value * (weeks + 4)) - col).coerceIn(0f, 1f)
            if (local <= 0f) return@forEachIndexed
            val color = when {
                v == -2f -> p.ice
                v < 0f -> p.surface2
                v == 0f -> p.surface2
                else -> p.primary.copy(alpha = 0.25f + 0.75f * v.coerceAtMost(1f))
            }
            val s = cell * (0.6f + 0.4f * local)
            val off = (cell - s) / 2
            drawRoundRect(
                color.copy(alpha = color.alpha * local),
                topLeft = Offset(col * (cell + gap) + off, row * (cell + gap) + off),
                size = Size(s, s),
                cornerRadius = CornerRadius(cell * 0.28f),
            )
        }
    }
}

@Composable
fun WeekBars(values: List<Int>, labels: List<String>, highlightLast: Boolean, modifier: Modifier = Modifier, suffix: String = "") {
    val p = pal
    val max = (values.maxOrNull() ?: 0).coerceAtLeast(1)
    val anim = remember { Animatable(0f) }
    LaunchedEffect(values) {
        anim.snapTo(0f)
        anim.animateTo(1f, tween(800, easing = FastOutSlowInEasing))
    }
    Row(modifier.fillMaxWidth().height(150.dp), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.Bottom) {
        values.forEachIndexed { i, v ->
            val last = highlightLast && i == values.lastIndex
            Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(if (v > 0) "$v$suffix" else "", style = T.tiny, color = if (last) p.primary else p.textDim)
                Gap(4.dp)
                Box(Modifier.fillMaxWidth().height(100.dp), contentAlignment = Alignment.BottomCenter) {
                    Canvas(Modifier.size(width = 22.dp, height = 100.dp)) {
                        val frac = (v.toFloat() / max) * anim.value
                        val h = (size.height * frac).coerceAtLeast(if (v > 0) 6f else 4f)
                        drawRoundRect(
                            if (last || v > 0) Brush.verticalGradient(listOf(p.secondary, p.primary)) else Brush.verticalGradient(listOf(p.surface2, p.surface2)),
                            topLeft = Offset(0f, size.height - h),
                            size = Size(size.width, h),
                            cornerRadius = CornerRadius(size.width / 2.5f),
                            alpha = if (last || v == 0) 1f else 0.55f,
                        )
                    }
                }
                Gap(6.dp)
                Text(labels.getOrElse(i) { "" }, style = T.tiny, color = if (last) p.text else p.textFaint)
            }
        }
    }
}

@Composable
fun Donut(parts: List<Pair<Color, Float>>, modifier: Modifier = Modifier, stroke: Dp = 18.dp) {
    val p = pal
    val anim = remember { Animatable(0f) }
    LaunchedEffect(parts.size) { anim.animateTo(1f, tween(1000, easing = FastOutSlowInEasing)) }
    Canvas(modifier) {
        val w = stroke.toPx()
        val sz = Size(size.width - w, size.height - w)
        val tl = Offset(w / 2, w / 2)
        drawArc(p.surface2, 0f, 360f, false, topLeft = tl, size = sz, style = Stroke(w))
        val total = parts.sumOf { it.second.toDouble() }.toFloat()
        if (total <= 0f) return@Canvas
        var start = -90f
        parts.forEach { (c, v) ->
            val sweep = 360f * (v / total) * anim.value
            drawArc(c, start + 1.5f, (sweep - 3f).coerceAtLeast(0.5f), false, topLeft = tl, size = sz, style = Stroke(w, cap = StrokeCap.Butt))
            start += sweep
        }
    }
}

fun tierColors(tier: Tier): List<Color> = when (tier) {
    Tier.BRONZE -> listOf(Color(0xFFF0B27A), Color(0xFFB87333))
    Tier.SILVER -> listOf(Color(0xFFF2F4F8), Color(0xFF9EA6B8))
    Tier.GOLD -> listOf(Color(0xFFFFE27A), Color(0xFFE09A12))
    Tier.PLATINUM -> listOf(Color(0xFFC8F6FF), Color(0xFF7C8CFF))
    Tier.SECRET -> listOf(Color(0xFFFF9EE5), Color(0xFF8B5CFF))
}

/** A round medal with a ribbon. Locked medals are grey; unlocked ones get a moving shine. */
@Composable
fun Medal(tier: Tier?, emoji: String, unlocked: Boolean, modifier: Modifier = Modifier, size: Dp = 64.dp, shine: Boolean = true) {
    val p = pal
    val inf = rememberInfiniteTransition(label = "medal")
    val sweep by inf.animateFloat(-1f, 2f, infiniteRepeatable(tween(2600, easing = LinearEasing)), label = "shine")
    Box(modifier.size(size), contentAlignment = Alignment.Center) {
        Canvas(Modifier.size(size)) {
            val r = this.size.minDimension / 2
            val c = Offset(this.size.width / 2, this.size.height / 2)
            val colors = if (unlocked && tier != null) tierColors(tier) else listOf(p.surface2, p.outline)
            drawCircle(Brush.linearGradient(colors, start = Offset(0f, 0f), end = Offset(this.size.width, this.size.height)), radius = r, center = c)
            drawCircle(Color.White.copy(alpha = if (unlocked) 0.35f else 0.06f), radius = r * 0.82f, center = c, style = Stroke(r * 0.06f))
            if (unlocked && shine) {
                val x = this.size.width * sweep
                drawCircle(
                    Brush.linearGradient(
                        listOf(Color.Transparent, Color.White.copy(alpha = 0.45f), Color.Transparent),
                        start = Offset(x - r, 0f), end = Offset(x + r * 0.2f, this.size.height),
                    ),
                    radius = r, center = c,
                )
            }
        }
        Text(
            if (unlocked || tier != Tier.SECRET) emoji else "?",
            style = T.h2.copy(fontSize = (size.value * 0.4f).sp),
            textAlign = TextAlign.Center,
            color = if (unlocked || tier != Tier.SECRET) Color.Unspecified else p.textFaint,
        )
        if (!unlocked && tier != Tier.SECRET) {
            Box(Modifier.size(size), contentAlignment = Alignment.Center) {
                Canvas(Modifier.size(size)) {
                    drawCircle(p.bg.copy(alpha = 0.55f), radius = this.size.minDimension / 2)
                }
            }
        }
    }
}
