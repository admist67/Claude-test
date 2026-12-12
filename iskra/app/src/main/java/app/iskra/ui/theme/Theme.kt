package app.iskra.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import app.iskra.R
import app.iskra.data.Shop
import app.iskra.data.ThemeMode

@Immutable
data class Palette(
    val dark: Boolean,
    val bg: Color,
    val surface: Color,
    val surface2: Color,
    val outline: Color,
    val text: Color,
    val textDim: Color,
    val textFaint: Color,
    val primary: Color,
    val secondary: Color,
    val success: Color = Color(0xFF2ED47A),
    val danger: Color = Color(0xFFFF5C6C),
    val ice: Color = Color(0xFF6CC8FF),
    val gold: Color = Color(0xFFFFC83D),
    val flame: Color = Color(0xFFFF7A3D),
) {
    val gradient: Brush get() = Brush.linearGradient(listOf(primary, secondary))
    val onPrimary: Color get() = Color.White
}

val LocalPalette = staticCompositionLocalOf { palette(true, "violet") }

val pal: Palette
    @Composable @ReadOnlyComposable get() = LocalPalette.current

fun palette(dark: Boolean, themeId: String): Palette {
    val tc = Shop.themeColors[themeId] ?: Shop.themeColors.getValue("violet")
    val primary = Color(tc.primary)
    val secondary = Color(tc.secondary)
    return if (dark) {
        Palette(
            dark = true,
            bg = Color(0xFF0E0E13),
            surface = Color(0xFF17171F),
            surface2 = Color(0xFF21212B),
            outline = Color(0xFF2C2C38),
            text = Color(0xFFF3F3F8),
            textDim = Color(0xFFA0A0B2),
            textFaint = Color(0xFF62627A),
            primary = primary,
            secondary = secondary,
        )
    } else {
        Palette(
            dark = false,
            bg = Color(0xFFF5F5FA),
            surface = Color(0xFFFFFFFF),
            surface2 = Color(0xFFEDEDF4),
            outline = Color(0xFFE0E0EA),
            text = Color(0xFF15151D),
            textDim = Color(0xFF656578),
            textFaint = Color(0xFFA5A5B8),
            primary = primary,
            secondary = secondary,
        )
    }
}

val Manrope = FontFamily(
    Font(R.font.manrope_regular, FontWeight.Normal),
    Font(R.font.manrope_medium, FontWeight.Medium),
    Font(R.font.manrope_semibold, FontWeight.SemiBold),
    Font(R.font.manrope_bold, FontWeight.Bold),
    Font(R.font.manrope_extrabold, FontWeight.ExtraBold),
)

object T {
    val display = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.ExtraBold, fontSize = 44.sp, lineHeight = 48.sp, letterSpacing = (-1).sp)
    val h1 = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.ExtraBold, fontSize = 28.sp, lineHeight = 34.sp, letterSpacing = (-0.5).sp)
    val h2 = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.ExtraBold, fontSize = 21.sp, lineHeight = 26.sp, letterSpacing = (-0.3).sp)
    val title = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 16.sp, lineHeight = 21.sp)
    val body = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Medium, fontSize = 15.sp, lineHeight = 21.sp)
    val label = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 13.sp, lineHeight = 17.sp)
    val caption = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.SemiBold, fontSize = 12.sp, lineHeight = 16.sp)
    val tiny = TextStyle(fontFamily = Manrope, fontWeight = FontWeight.Bold, fontSize = 10.sp, lineHeight = 12.sp)
}

@Composable
fun IskraTheme(mode: ThemeMode, themeId: String, content: @Composable () -> Unit) {
    val dark = when (mode) {
        ThemeMode.SYSTEM -> isSystemInDarkTheme()
        ThemeMode.DARK -> true
        ThemeMode.LIGHT -> false
    }
    val p = palette(dark, themeId)
    val scheme = if (dark) {
        darkColorScheme(
            primary = p.primary, secondary = p.secondary, background = p.bg, surface = p.surface,
            surfaceVariant = p.surface2, onBackground = p.text, onSurface = p.text, onSurfaceVariant = p.textDim,
            outline = p.outline, surfaceContainerHigh = p.surface2, surfaceContainer = p.surface,
            surfaceContainerHighest = p.surface2, surfaceContainerLow = p.surface,
        )
    } else {
        lightColorScheme(
            primary = p.primary, secondary = p.secondary, background = p.bg, surface = p.surface,
            surfaceVariant = p.surface2, onBackground = p.text, onSurface = p.text, onSurfaceVariant = p.textDim,
            outline = p.outline, surfaceContainerHigh = p.surface, surfaceContainer = p.surface,
            surfaceContainerHighest = p.surface2, surfaceContainerLow = p.surface,
        )
    }
    MaterialTheme(colorScheme = scheme) {
        CompositionLocalProvider(
            LocalPalette provides p,
            LocalContentColor provides p.text,
            LocalTextStyle provides T.body,
        ) { content() }
    }
}
