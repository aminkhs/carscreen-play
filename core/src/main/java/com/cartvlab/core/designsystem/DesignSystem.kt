package com.cartvlab.core.designsystem

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.path
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.cartvlab.core.R

/**
 * KHS / Binusha Design System v1.1 — "Friendly by design. Bold by nature."
 * Off-white calm canvas (#F5F5F2), bold dark feature surfaces (#161715),
 * primary lime actions (#D4FA56), soft pastel category coding, and Estedad typography.
 */
object KhsRadius {
    val Sm: Dp = 12.dp
    val Md: Dp = 20.dp
    val Card: Dp = 28.dp
    val Feature: Dp = 40.dp
    val Pill: Dp = 999.dp
}

val KhsFontFamily = FontFamily(
    Font(R.font.estedad_regular, FontWeight.Normal),
    Font(R.font.estedad_medium, FontWeight.Medium),
    Font(R.font.estedad_semibold, FontWeight.SemiBold),
    Font(R.font.estedad_bold, FontWeight.Bold),
    Font(R.font.estedad_extrabold, FontWeight.ExtraBold)
)

@Immutable
data class KhsColorTokens(
    val isDark: Boolean,
    val lime: Color,
    val limeHover: Color,
    val limeInk: Color,
    val ink: Color,
    val canvas: Color,
    val surface: Color,
    val surfaceAlt: Color,
    val border: Color,
    val muted: Color,
    val mint: Color,
    val mintInk: Color,
    val butter: Color,
    val butterInk: Color,
    val sky: Color,
    val skyInk: Color,
    val lilac: Color,
    val lilacInk: Color,
    val darkCard: Color,
    val darkCardInk: Color,
    val darkCardMuted: Color,
    val success: Color,
    val successBg: Color,
    val warning: Color,
    val warningBg: Color,
    val error: Color,
    val errorBg: Color,
    val focus: Color
)

val KhsLightColors = KhsColorTokens(
    isDark = false,
    lime = Color(0xFFD4FA56),
    limeHover = Color(0xFFBDE73F),
    limeInk = Color(0xFF161715),
    ink = Color(0xFF161715),
    canvas = Color(0xFFF5F5F2),
    surface = Color(0xFFFFFFFF),
    surfaceAlt = Color(0xFFE8E9E4),
    border = Color(0xFFD9DCD5),
    muted = Color(0xFF555A51),
    mint = Color(0xFFC9EDCF),
    mintInk = Color(0xFF163C26),
    butter = Color(0xFFF8E58D),
    butterInk = Color(0xFF514116),
    sky = Color(0xFFB9DDF5),
    skyInk = Color(0xFF173C57),
    lilac = Color(0xFFDED3F7),
    lilacInk = Color(0xFF443567),
    darkCard = Color(0xFF161715),
    darkCardInk = Color(0xFFFFFFFF),
    darkCardMuted = Color(0xFFBAC0B5),
    success = Color(0xFF216B43),
    successBg = Color(0xFFC9EDCF),
    warning = Color(0xFF885300),
    warningBg = Color(0xFFF8E58D),
    error = Color(0xFFB42318),
    errorBg = Color(0xFFFCE4E2),
    focus = Color(0xFF2A5AC8)
)

val KhsDarkColors = KhsColorTokens(
    isDark = true,
    lime = Color(0xFFD4FA56),
    limeHover = Color(0xFFBDE73F),
    limeInk = Color(0xFF161715),
    ink = Color(0xFFF7F8F5),
    canvas = Color(0xFF10110F),
    surface = Color(0xFF1C1E1A),
    surfaceAlt = Color(0xFF2A2D27),
    border = Color(0xFF3F453A),
    muted = Color(0xFFBAC0B5),
    mint = Color(0xFF1B3324),
    mintInk = Color(0xFFC9EDCF),
    butter = Color(0xFF362E14),
    butterInk = Color(0xFFF8E58D),
    sky = Color(0xFF162C3D),
    skyInk = Color(0xFFB9DDF5),
    lilac = Color(0xFF2B233F),
    lilacInk = Color(0xFFDED3F7),
    darkCard = Color(0xFF252822),
    darkCardInk = Color(0xFFF7F8F5),
    darkCardMuted = Color(0xFFBAC0B5),
    success = Color(0xFF7BE5A8),
    successBg = Color(0xFF173323),
    warning = Color(0xFFF8D068),
    warningBg = Color(0xFF362B12),
    error = Color(0xFFFF8A80),
    errorBg = Color(0xFF3D1917),
    focus = Color(0xFF7AA2F7)
)

val LocalKhsColors = staticCompositionLocalOf { KhsLightColors }

object KhsTheme {
    val colors: KhsColorTokens
        @Composable @ReadOnlyComposable get() = LocalKhsColors.current
}

private val KhsTypography = Typography(
    displaySmall = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.ExtraBold, fontSize = 32.sp, lineHeight = 38.sp),
    headlineLarge = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Bold, fontSize = 28.sp, lineHeight = 35.sp),
    headlineMedium = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Bold, fontSize = 24.sp, lineHeight = 31.sp),
    headlineSmall = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Bold, fontSize = 20.sp, lineHeight = 27.sp),
    titleLarge = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Bold, fontSize = 18.sp, lineHeight = 24.sp),
    titleMedium = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, lineHeight = 22.sp),
    titleSmall = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, lineHeight = 20.sp),
    bodyLarge = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Normal, fontSize = 16.sp, lineHeight = 25.sp),
    bodyMedium = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Normal, fontSize = 14.sp, lineHeight = 22.sp),
    bodySmall = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Normal, fontSize = 12.sp, lineHeight = 18.sp),
    labelLarge = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, lineHeight = 19.sp),
    labelMedium = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.SemiBold, fontSize = 12.sp, lineHeight = 16.sp),
    labelSmall = TextStyle(fontFamily = KhsFontFamily, fontWeight = FontWeight.Medium, fontSize = 11.sp, lineHeight = 15.sp)
)

private val KhsShapes = Shapes(
    small = RoundedCornerShape(KhsRadius.Sm),
    medium = RoundedCornerShape(KhsRadius.Md),
    large = RoundedCornerShape(KhsRadius.Card),
    extraLarge = RoundedCornerShape(KhsRadius.Feature)
)

@Composable
fun LabTheme(theme: String = "Light", content: @Composable () -> Unit) {
    val dark = theme == "Dark" || (theme == "System" && isSystemInDarkTheme())
    val tokens = if (dark) KhsDarkColors else KhsLightColors
    val scheme = if (dark) {
        darkColorScheme(
            primary = tokens.lime,
            onPrimary = tokens.limeInk,
            primaryContainer = tokens.mint,
            onPrimaryContainer = tokens.mintInk,
            secondary = tokens.sky,
            onSecondary = tokens.skyInk,
            secondaryContainer = tokens.surfaceAlt,
            onSecondaryContainer = tokens.ink,
            tertiary = tokens.butter,
            onTertiary = tokens.butterInk,
            background = tokens.canvas,
            onBackground = tokens.ink,
            surface = tokens.surface,
            onSurface = tokens.ink,
            surfaceVariant = tokens.surfaceAlt,
            onSurfaceVariant = tokens.muted,
            surfaceContainer = tokens.surface,
            surfaceContainerHigh = tokens.surfaceAlt,
            surfaceContainerHighest = tokens.darkCard,
            outline = tokens.border,
            outlineVariant = tokens.border,
            error = tokens.error,
            onError = Color(0xFF161715),
            errorContainer = tokens.errorBg,
            onErrorContainer = tokens.error
        )
    } else {
        lightColorScheme(
            primary = tokens.lime,
            onPrimary = tokens.limeInk,
            primaryContainer = tokens.mint,
            onPrimaryContainer = tokens.mintInk,
            secondary = tokens.ink,
            onSecondary = Color.White,
            secondaryContainer = tokens.surfaceAlt,
            onSecondaryContainer = tokens.ink,
            tertiary = tokens.butter,
            onTertiary = tokens.butterInk,
            background = tokens.canvas,
            onBackground = tokens.ink,
            surface = tokens.surface,
            onSurface = tokens.ink,
            surfaceVariant = tokens.surfaceAlt,
            onSurfaceVariant = tokens.muted,
            surfaceContainer = tokens.surface,
            surfaceContainerHigh = tokens.surfaceAlt,
            surfaceContainerHighest = tokens.surfaceAlt,
            outline = tokens.border,
            outlineVariant = tokens.border,
            error = tokens.error,
            onError = Color.White,
            errorContainer = tokens.errorBg,
            onErrorContainer = tokens.error
        )
    }
    CompositionLocalProvider(LocalKhsColors provides tokens) {
        MaterialTheme(
            colorScheme = scheme,
            typography = KhsTypography,
            shapes = KhsShapes,
            content = content
        )
    }
}

enum class KhsCardTone { NEUTRAL, ALT, MINT, BUTTER, SKY, LILAC, DARK, LIME, SUCCESS, ERROR }

@Composable
private fun cardStyle(tone: KhsCardTone): Triple<Color, Color, BorderStroke?> {
    val c = KhsTheme.colors
    return when (tone) {
        KhsCardTone.NEUTRAL -> Triple(c.surface, c.ink, BorderStroke(1.dp, c.border))
        KhsCardTone.ALT -> Triple(c.surfaceAlt, c.ink, null)
        KhsCardTone.MINT -> Triple(c.mint, c.mintInk, null)
        KhsCardTone.BUTTER -> Triple(c.butter, c.butterInk, null)
        KhsCardTone.SKY -> Triple(c.sky, c.skyInk, null)
        KhsCardTone.LILAC -> Triple(c.lilac, c.lilacInk, null)
        KhsCardTone.DARK -> Triple(c.darkCard, c.darkCardInk, if (c.isDark) BorderStroke(1.dp, c.border) else null)
        KhsCardTone.LIME -> Triple(c.lime, c.limeInk, null)
        KhsCardTone.SUCCESS -> Triple(c.successBg, if (c.isDark) c.success else c.mintInk, null)
        KhsCardTone.ERROR -> Triple(c.errorBg, c.error, BorderStroke(1.dp, c.error.copy(alpha = 0.25f)))
    }
}

@Composable
fun KhsCard(
    modifier: Modifier = Modifier,
    tone: KhsCardTone = KhsCardTone.NEUTRAL,
    shape: Shape = RoundedCornerShape(KhsRadius.Card),
    padding: PaddingValues = PaddingValues(20.dp),
    content: @Composable ColumnScope.() -> Unit
) {
    val (bg, fg, border) = cardStyle(tone)
    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = shape,
        color = bg,
        contentColor = fg,
        border = border
    ) {
        Column(Modifier.padding(padding), verticalArrangement = Arrangement.spacedBy(10.dp), content = content)
    }
}

@Composable
fun KhsClickableCard(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    tone: KhsCardTone = KhsCardTone.NEUTRAL,
    shape: Shape = RoundedCornerShape(KhsRadius.Card),
    padding: PaddingValues = PaddingValues(20.dp),
    content: @Composable ColumnScope.() -> Unit
) {
    val (bg, fg, border) = cardStyle(tone)
    Surface(
        onClick = onClick,
        modifier = modifier.fillMaxWidth(),
        shape = shape,
        color = bg,
        contentColor = fg,
        border = border
    ) {
        Column(Modifier.padding(padding), verticalArrangement = Arrangement.spacedBy(10.dp), content = content)
    }
}

@Composable
fun KhsPrimaryButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    icon: ImageVector? = null
) {
    val c = KhsTheme.colors
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.heightIn(min = 48.dp),
        shape = CircleShape,
        colors = ButtonDefaults.buttonColors(
            containerColor = c.lime,
            contentColor = c.limeInk,
            disabledContainerColor = c.surfaceAlt,
            disabledContentColor = c.muted
        ),
        contentPadding = PaddingValues(horizontal = 22.dp, vertical = 12.dp)
    ) {
        if (icon != null) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(8.dp))
        }
        Text(text, style = MaterialTheme.typography.labelLarge)
    }
}

@Composable
fun KhsDarkButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    icon: ImageVector? = null
) {
    val c = KhsTheme.colors
    val bg = Color(0xFF161715)
    val fg = Color.White
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.heightIn(min = 48.dp),
        shape = CircleShape,
        colors = ButtonDefaults.buttonColors(
            containerColor = bg,
            contentColor = fg,
            disabledContainerColor = c.surfaceAlt,
            disabledContentColor = c.muted
        ),
        contentPadding = PaddingValues(horizontal = 22.dp, vertical = 12.dp)
    ) {
        if (icon != null) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(8.dp))
        }
        Text(text, style = MaterialTheme.typography.labelLarge)
    }
}

@Composable
fun KhsOutlineButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    borderColor: Color = KhsTheme.colors.border,
    contentColor: Color = KhsTheme.colors.ink,
    icon: ImageVector? = null
) {
    OutlinedButton(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.heightIn(min = 48.dp),
        shape = CircleShape,
        border = BorderStroke(1.dp, if (enabled) borderColor else borderColor.copy(alpha = 0.4f)),
        colors = ButtonDefaults.outlinedButtonColors(contentColor = contentColor),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 12.dp)
    ) {
        if (icon != null) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.width(8.dp))
        }
        Text(text, style = MaterialTheme.typography.labelLarge)
    }
}

@Composable
fun KhsBadge(
    text: String,
    modifier: Modifier = Modifier,
    containerColor: Color = KhsTheme.colors.surfaceAlt,
    contentColor: Color = KhsTheme.colors.ink
) {
    Surface(
        modifier = modifier,
        shape = CircleShape,
        color = containerColor,
        contentColor = contentColor
    ) {
        Text(
            text = text,
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp)
        )
    }
}

@Composable
fun KhsChoiceChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val c = KhsTheme.colors
    Surface(
        onClick = onClick,
        modifier = modifier.heightIn(min = 40.dp),
        shape = CircleShape,
        color = if (selected) c.lime else c.surface,
        contentColor = if (selected) c.limeInk else c.ink,
        border = if (selected) null else BorderStroke(1.dp, c.border)
    ) {
        Box(Modifier.padding(horizontal = 16.dp, vertical = 9.dp), contentAlignment = Alignment.Center) {
            Text(label, style = MaterialTheme.typography.labelMedium)
        }
    }
}

@Composable
fun KhsTextField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    singleLine: Boolean = true,
    placeholder: String? = null,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
    keyboardActions: KeyboardActions = KeyboardActions.Default
) {
    val c = KhsTheme.colors
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        enabled = enabled,
        singleLine = singleLine,
        label = { Text(label) },
        placeholder = placeholder?.let { { Text(it, color = c.muted) } },
        shape = RoundedCornerShape(KhsRadius.Md),
        keyboardOptions = keyboardOptions,
        keyboardActions = keyboardActions,
        colors = OutlinedTextFieldDefaults.colors(
            focusedBorderColor = c.focus,
            unfocusedBorderColor = c.border,
            focusedContainerColor = c.surface,
            unfocusedContainerColor = c.surface,
            disabledContainerColor = c.surfaceAlt,
            focusedLabelColor = c.focus,
            unfocusedLabelColor = c.muted,
            cursorColor = c.ink
        ),
        modifier = modifier.fillMaxWidth()
    )
}

@Composable
fun KhsStatusBanner(
    text: String,
    tone: KhsCardTone = KhsCardTone.SKY,
    modifier: Modifier = Modifier,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null
) {
    val (bg, fg, border) = cardStyle(tone)
    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(KhsRadius.Md),
        color = bg,
        contentColor = fg,
        border = border
    ) {
        Row(
            Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(text, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
            if (actionLabel != null && onAction != null) {
                TextButton(
                    onClick = onAction,
                    colors = ButtonDefaults.textButtonColors(contentColor = fg),
                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp)
                ) { Text(actionLabel, style = MaterialTheme.typography.labelMedium) }
            }
        }
    }
}

@Composable
fun InfoCard(
    title: String,
    body: String,
    modifier: Modifier = Modifier,
    tone: KhsCardTone = KhsCardTone.NEUTRAL,
    badge: String? = null
) {
    KhsCard(modifier = modifier, tone = tone) {
        if (badge != null) {
            val c = KhsTheme.colors
            KhsBadge(
                text = badge,
                containerColor = if (tone == KhsCardTone.DARK) c.lime else c.surfaceAlt,
                contentColor = if (tone == KhsCardTone.DARK) c.limeInk else c.ink
            )
        }
        Text(title, style = MaterialTheme.typography.titleMedium)
        Text(
            body,
            style = MaterialTheme.typography.bodyMedium,
            color = LocalContentColor.current.copy(alpha = 0.82f)
        )
    }
}

@Composable
fun SectionTitle(text: String, modifier: Modifier = Modifier) {
    Text(text, style = MaterialTheme.typography.headlineSmall, modifier = modifier)
}

/** Crisp geometric KHS vector icons (no heavy icon pack dependency). */
object KhsIcons {
    private fun strokeIcon(name: String, block: androidx.compose.ui.graphics.vector.ImageVector.Builder.() -> Unit): ImageVector =
        ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f).apply(block).build()

    val Home: ImageVector by lazy {
        strokeIcon("Home") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(3f, 10.5f); lineTo(12f, 3f); lineTo(21f, 10.5f)
                moveTo(5.5f, 9.5f); lineTo(5.5f, 20f); lineTo(18.5f, 20f); lineTo(18.5f, 9.5f)
                moveTo(9.5f, 20f); lineTo(9.5f, 14f); lineTo(14.5f, 14f); lineTo(14.5f, 20f)
            }
        }
    }
    val Car: ImageVector by lazy {
        strokeIcon("Car") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(5f, 11f); lineTo(7f, 6f); lineTo(17f, 6f); lineTo(19f, 11f)
                moveTo(3f, 11f); lineTo(21f, 11f); lineTo(21f, 17f); lineTo(3f, 17f); close()
                moveTo(6f, 17f); lineTo(6f, 19.5f); moveTo(18f, 17f); lineTo(18f, 19.5f)
                moveTo(7f, 14f); lineTo(7.5f, 14f); moveTo(16.5f, 14f); lineTo(17f, 14f)
            }
        }
    }
    val Play: ImageVector by lazy {
        strokeIcon("Play") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(7f, 5f); lineTo(19f, 12f); lineTo(7f, 19f); close()
            }
        }
    }
    val Globe: ImageVector by lazy {
        strokeIcon("Globe") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(12f, 3f); arcTo(9f, 9f, 0f, true, true, 11.99f, 3f)
                moveTo(3f, 12f); lineTo(21f, 12f)
                moveTo(12f, 3f); curveTo(14.5f, 6f, 15.5f, 9f, 15.5f, 12f); curveTo(15.5f, 15f, 14.5f, 18f, 12f, 21f)
                moveTo(12f, 3f); curveTo(9.5f, 6f, 8.5f, 9f, 8.5f, 12f); curveTo(8.5f, 15f, 9.5f, 18f, 12f, 21f)
            }
        }
    }
    val Cast: ImageVector by lazy {
        strokeIcon("Cast") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(3f, 7f); lineTo(3f, 5f); lineTo(21f, 5f); lineTo(21f, 19f); lineTo(14f, 19f)
                moveTo(3f, 19f); lineTo(3.5f, 19f)
                moveTo(3f, 15f); curveTo(5.2f, 15f, 7f, 16.8f, 7f, 19f)
                moveTo(3f, 11f); curveTo(7.4f, 11f, 11f, 14.6f, 11f, 19f)
            }
        }
    }
    val Diagnostics: ImageVector by lazy {
        strokeIcon("Diagnostics") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(3f, 12f); lineTo(7f, 12f); lineTo(10f, 5f); lineTo(14f, 19f); lineTo(17f, 12f); lineTo(21f, 12f)
            }
        }
    }
    val Settings: ImageVector by lazy {
        strokeIcon("Settings") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(12f, 8.5f); arcTo(3.5f, 3.5f, 0f, true, true, 11.99f, 8.5f)
                moveTo(12f, 3f); lineTo(12f, 5.5f); moveTo(12f, 18.5f); lineTo(12f, 21f)
                moveTo(3f, 12f); lineTo(5.5f, 12f); moveTo(18.5f, 12f); lineTo(21f, 12f)
                moveTo(5.6f, 5.6f); lineTo(7.4f, 7.4f); moveTo(16.6f, 16.6f); lineTo(18.4f, 18.4f)
                moveTo(18.4f, 5.6f); lineTo(16.6f, 7.4f); moveTo(7.4f, 16.6f); lineTo(5.6f, 18.4f)
            }
        }
    }
    val Camera: ImageVector by lazy {
        strokeIcon("Camera") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(4f, 7.5f); lineTo(7.5f, 7.5f); lineTo(9.5f, 5f); lineTo(14.5f, 5f); lineTo(16.5f, 7.5f); lineTo(20f, 7.5f)
                lineTo(20f, 19f); lineTo(4f, 19f); close()
                moveTo(12f, 10f); arcTo(3.2f, 3.2f, 0f, true, true, 11.99f, 10f)
            }
        }
    }
    val Back: ImageVector by lazy {
        strokeIcon("Back") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(15f, 6f); lineTo(9f, 12f); lineTo(15f, 18f)
            }
        }
    }
    val Forward: ImageVector by lazy {
        strokeIcon("Forward") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(9f, 6f); lineTo(15f, 12f); lineTo(9f, 18f)
            }
        }
    }
    val Display: ImageVector by lazy {
        strokeIcon("Display") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(3f, 5f); lineTo(21f, 5f); lineTo(21f, 16f); lineTo(3f, 16f); close()
                moveTo(8f, 20f); lineTo(16f, 20f); moveTo(12f, 16f); lineTo(12f, 20f)
            }
        }
    }
    val Check: ImageVector by lazy {
        strokeIcon("Check") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2.2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(5f, 12.5f); lineTo(10f, 17.5f); lineTo(19f, 7.5f)
            }
        }
    }
    val Refresh: ImageVector by lazy {
        strokeIcon("Refresh") {
            path(stroke = SolidColor(Color.Black), strokeLineWidth = 2f, strokeLineCap = StrokeCap.Round, strokeLineJoin = StrokeJoin.Round) {
                moveTo(20f, 11f); arcTo(8f, 8f, 0f, true, false, 18.2f, 17f)
                moveTo(20f, 5f); lineTo(20f, 11f); lineTo(14f, 11f)
            }
        }
    }
}
