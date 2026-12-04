package com.water.widget.ui

import android.os.Build
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.core.SpringSpec
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.water.widget.AppThemeMode

/** Theme-aware colors for water status, feedback, and layered surfaces. */
data class WaterSemanticColors(
    val waterStrong: Color,
    val danger: Color,
    val onDanger: Color,
    val surfaceRaised: Color,
    val outlineSoft: Color,
    val scrim: Color
)

private val LocalWaterSemanticColors = staticCompositionLocalOf {
    WaterSemanticColors(
        waterStrong = Color(0xFF00677D),
        danger = Color(0xFFBA1A1A),
        onDanger = Color.White,
        surfaceRaised = Color(0xFFE3E9EB),
        outlineSoft = Color(0xFFBFC8CB),
        scrim = Color(0x99000000)
    )
}

/** Shared semantic tokens. Read [colors] inside a [WaterTheme]. */
object WaterThemeTokens {
    val colors: WaterSemanticColors
        @Composable
        @ReadOnlyComposable
        get() = LocalWaterSemanticColors.current
}

/**
 * MD3 shape scale. Component shortcuts stay for the existing screens, but every value now maps to
 * a spec token instead of an ad-hoc radius.
 */
object WaterShapeTokens {
    /** 8dp small: text fields, menus, compact chips. */
    val compact = RoundedCornerShape(8.dp)

    /** 16dp：卡片与容器，对齐 c001apk/miuix 更圆润的观感（MD3 large 档）。 */
    val card = RoundedCornerShape(16.dp)

    /** 28dp extra-large: dialogs, sheets, prominent containers. */
    val prominent = RoundedCornerShape(28.dp)

    /** 32dp expressive hero container. */
    val hero = RoundedCornerShape(32.dp)

    val pill = RoundedCornerShape(percent = 50)

    internal val material = WaterShapes
}

/**
 * MD3 8dp 间距体系。所有外边距、内边距与组件间距都应取自这里，
 * 避免散落的 5dp/10dp/20dp 魔法数值，保证不同屏幕下节奏一致。
 */
object WaterSpacing {
    /** 4dp：最紧凑的图标/文字间距。 */
    val xs = 4.dp

    /** 8dp：组件内部的最小节奏步长。 */
    val sm = 8.dp

    /** 12dp：紧凑卡片内边距与相邻元素间距。 */
    val md = 12.dp

    /** 16dp：卡片内边距、标准留白。 */
    val lg = 16.dp

    /** 24dp：区块之间的主要留白。 */
    val xl = 24.dp

    /** 32dp：页首/页尾的大留白。 */
    val xxl = 32.dp

    /** 紧凑窗口（手机）的正文水平边距，MD3 规范为 16dp。 */
    val screenGutter = 16.dp

    /** 卡片内容的标准内边距。 */
    val cardPadding = 16.dp
}

val WaterShapes = Shapes(
    extraSmall = RoundedCornerShape(4.dp),
    small = RoundedCornerShape(8.dp),
    medium = RoundedCornerShape(16.dp),
    large = RoundedCornerShape(20.dp),
    extraLarge = RoundedCornerShape(28.dp)
)

/** MD3 type scale. Roboto is the platform default; Chinese falls back to the system CJK face. */
val WaterTypography = Typography(
    displayLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 57.sp,
        lineHeight = 64.sp,
        letterSpacing = (-0.25).sp
    ),
    displayMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 45.sp,
        lineHeight = 52.sp,
        letterSpacing = 0.sp
    ),
    displaySmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 36.sp,
        lineHeight = 44.sp,
        letterSpacing = 0.sp
    ),
    headlineLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 32.sp,
        lineHeight = 40.sp,
        letterSpacing = 0.sp
    ),
    headlineMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 28.sp,
        lineHeight = 36.sp,
        letterSpacing = 0.sp
    ),
    headlineSmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 24.sp,
        lineHeight = 32.sp,
        letterSpacing = 0.sp
    ),
    titleLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 22.sp,
        lineHeight = 28.sp,
        letterSpacing = 0.sp
    ),
    titleMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 16.sp,
        lineHeight = 24.sp,
        letterSpacing = 0.15.sp
    ),
    titleSmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 14.sp,
        lineHeight = 20.sp,
        letterSpacing = 0.1.sp
    ),
    bodyLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 16.sp,
        lineHeight = 24.sp,
        letterSpacing = 0.5.sp
    ),
    bodyMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 14.sp,
        lineHeight = 20.sp,
        letterSpacing = 0.25.sp
    ),
    bodySmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Normal,
        fontSize = 12.sp,
        lineHeight = 16.sp,
        letterSpacing = 0.4.sp
    ),
    labelLarge = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 14.sp,
        lineHeight = 20.sp,
        letterSpacing = 0.1.sp
    ),
    labelMedium = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 12.sp,
        lineHeight = 16.sp,
        letterSpacing = 0.5.sp
    ),
    labelSmall = TextStyle(
        fontFamily = FontFamily.SansSerif,
        fontWeight = FontWeight.Medium,
        fontSize = 11.sp,
        lineHeight = 16.sp,
        letterSpacing = 0.5.sp
    )
)

/** MD3 motion tokens: spring physics for components, emphasized curves for screen transitions. */
object WaterMotion {
    val standard: FiniteAnimationSpec<Float> =
        tween(durationMillis = 300, easing = CubicBezierEasing(0.2f, 0f, 0f, 1f))
    val emphasized: FiniteAnimationSpec<Float> =
        tween(durationMillis = 500, easing = CubicBezierEasing(0.2f, 0f, 0f, 1f))
    val emphasizedDecelerate: FiniteAnimationSpec<Float> =
        tween(durationMillis = 400, easing = CubicBezierEasing(0.05f, 0.7f, 0.1f, 1f))
    val emphasizedAccelerate: FiniteAnimationSpec<Float> =
        tween(durationMillis = 200, easing = CubicBezierEasing(0.3f, 0f, 0.8f, 0.15f))

    val colorStandard: FiniteAnimationSpec<Color> =
        tween(durationMillis = 300, easing = CubicBezierEasing(0.2f, 0f, 0f, 1f))
    val colorEmphasized: FiniteAnimationSpec<Color> =
        tween(durationMillis = 500, easing = CubicBezierEasing(0.2f, 0f, 0f, 1f))

    fun <T> spatial(dampingRatio: Float = 0.8f, stiffness: Float = 380f): SpringSpec<T> =
        spring(dampingRatio = dampingRatio, stiffness = stiffness)
}

private val LightColors = lightColorScheme(
    primary = Color(0xFF00677D),
    onPrimary = Color(0xFFFFFFFF),
    primaryContainer = Color(0xFFB4EBFF),
    onPrimaryContainer = Color(0xFF001F27),
    secondary = Color(0xFF4B6268),
    onSecondary = Color(0xFFFFFFFF),
    secondaryContainer = Color(0xFFCDE7EE),
    onSecondaryContainer = Color(0xFF061F24),
    tertiary = Color(0xFF7A5900),
    onTertiary = Color(0xFFFFFFFF),
    tertiaryContainer = Color(0xFFFFDEA8),
    onTertiaryContainer = Color(0xFF271900),
    error = Color(0xFFBA1A1A),
    onError = Color(0xFFFFFFFF),
    errorContainer = Color(0xFFFFDAD6),
    onErrorContainer = Color(0xFF410002),
    background = Color(0xFFF5FAFC),
    onBackground = Color(0xFF171C1E),
    surface = Color(0xFFF5FAFC),
    onSurface = Color(0xFF171C1E),
    surfaceVariant = Color(0xFFDBE4E7),
    onSurfaceVariant = Color(0xFF3F484B),
    outline = Color(0xFF6F797C),
    outlineVariant = Color(0xFFBFC8CB),
    scrim = Color(0xFF000000),
    inverseSurface = Color(0xFF2B3133),
    inverseOnSurface = Color(0xFFECF1F3),
    inversePrimary = Color(0xFF5DD5F8),
    surfaceDim = Color(0xFFD5DBDD),
    surfaceBright = Color(0xFFF5FAFC),
    surfaceContainerLowest = Color(0xFFFFFFFF),
    surfaceContainerLow = Color(0xFFEFF4F6),
    surfaceContainer = Color(0xFFE9EFF1),
    surfaceContainerHigh = Color(0xFFE3E9EB),
    surfaceContainerHighest = Color(0xFFDDE3E5)
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFF5DD5F8),
    onPrimary = Color(0xFF003641),
    primaryContainer = Color(0xFF004E60),
    onPrimaryContainer = Color(0xFFB4EBFF),
    secondary = Color(0xFFB1CBD1),
    onSecondary = Color(0xFF1C3439),
    secondaryContainer = Color(0xFF334B50),
    onSecondaryContainer = Color(0xFFCDE7EE),
    tertiary = Color(0xFFF5BE48),
    onTertiary = Color(0xFF412D00),
    tertiaryContainer = Color(0xFF5E4200),
    onTertiaryContainer = Color(0xFFFFDEA8),
    error = Color(0xFFFFB4AB),
    onError = Color(0xFF690005),
    errorContainer = Color(0xFF93000A),
    onErrorContainer = Color(0xFFFFDAD6),
    background = Color(0xFF0E1416),
    onBackground = Color(0xFFDDE3E5),
    surface = Color(0xFF0E1416),
    onSurface = Color(0xFFDDE3E5),
    surfaceVariant = Color(0xFF3F484B),
    onSurfaceVariant = Color(0xFFBFC8CB),
    outline = Color(0xFF899396),
    outlineVariant = Color(0xFF3F484B),
    scrim = Color(0xFF000000),
    inverseSurface = Color(0xFFDDE3E5),
    inverseOnSurface = Color(0xFF2B3133),
    inversePrimary = Color(0xFF00677D),
    surfaceDim = Color(0xFF0E1416),
    surfaceBright = Color(0xFF343A3C),
    surfaceContainerLowest = Color(0xFF090F11),
    surfaceContainerLow = Color(0xFF171C1E),
    surfaceContainer = Color(0xFF1B2123),
    surfaceContainerHigh = Color(0xFF252B2D),
    surfaceContainerHighest = Color(0xFF303638)
)

@Composable
fun WaterTheme(
    mode: AppThemeMode = AppThemeMode.SYSTEM,
    dynamicColor: Boolean = false,
    content: @Composable () -> Unit
) {
    val context = LocalContext.current
    val darkTheme = when (mode) {
        AppThemeMode.SYSTEM -> isSystemInDarkTheme()
        AppThemeMode.LIGHT -> false
        AppThemeMode.DARK -> true
    }
    val colorScheme = when {
        dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S ->
            if (darkTheme) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        darkTheme -> DarkColors
        else -> LightColors
    }
    val semanticColors = WaterSemanticColors(
        waterStrong = colorScheme.primary,
        danger = colorScheme.error,
        onDanger = colorScheme.onError,
        surfaceRaised = colorScheme.surfaceContainerHigh,
        outlineSoft = colorScheme.outlineVariant,
        scrim = colorScheme.scrim.copy(alpha = 0.6f)
    )

    CompositionLocalProvider(
        LocalWaterSemanticColors provides semanticColors
    ) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = WaterTypography,
            shapes = WaterShapes,
            content = content
        )
    }
}
