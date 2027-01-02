package com.atmos.weather.mono

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

object Space {
    val xs = 4.dp
    val s = 8.dp
    val m = 12.dp
    val l = 16.dp
    val edge = 20.dp
    val xl = 24.dp
    val xxl = 32.dp
}

internal data class WeatherPalette(val sky: Color, val deep: Color, val glass: Color, val highlight: Color, val accent: Color)

internal fun weatherPalette(code: Int): WeatherPalette = when (code) {
    0, 1 -> WeatherPalette(Color(0xFF2369A8), Color(0xFF071A36), Color(0xFF1D4770), Color(0xFFFFD77A), Color(0xFFFFC857))
    2 -> WeatherPalette(Color(0xFF456A91), Color(0xFF101F39), Color(0xFF314D70), Color(0xFFE6F1FF), Color(0xFFB6D9FF))
    3 -> WeatherPalette(Color(0xFF53677C), Color(0xFF111D2D), Color(0xFF34485F), Color(0xFFE2EAF2), Color(0xFFC1D0DF))
    45, 48 -> WeatherPalette(Color(0xFF667783), Color(0xFF1B2935), Color(0xFF40525F), Color(0xFFE3EAED), Color(0xFFC9D8E0))
    in 51..67, in 80..82 -> WeatherPalette(Color(0xFF315D9B), Color(0xFF101B42), Color(0xFF293D72), Color(0xFFB8D5FF), Color(0xFF78B8FF))
    in 71..77, 85, 86 -> WeatherPalette(Color(0xFF4B829B), Color(0xFF102B3C), Color(0xFF31596E), Color(0xFFE5FAFF), Color(0xFFA9E6F7))
    in 95..99 -> WeatherPalette(Color(0xFF403879), Color(0xFF100F2D), Color(0xFF30295F), Color(0xFFD3C4FF), Color(0xFFA997FF))
    else -> WeatherPalette(Color(0xFF285E91), Color(0xFF0B1C34), Color(0xFF21466B), Color(0xFFD7E8FF), Color(0xFF9CCBFF))
}

private val Ink = Color(0xFFF7FAFF)
private val Muted = Color(0xFFD1DCEC)

@Composable
fun MonoTheme(weatherCode: Int = 0, content: @Composable () -> Unit) {
    val p = weatherPalette(weatherCode)
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = p.accent, onPrimary = Color(0xFF081426),
            secondary = p.highlight, onSecondary = Color(0xFF101827),
            background = p.deep, onBackground = Ink,
            surface = p.deep, onSurface = Ink,
            surfaceVariant = p.glass, onSurfaceVariant = Muted,
            surfaceContainerLowest = p.deep,
            surfaceContainerLow = p.glass.copy(alpha = 0.42f),
            surfaceContainer = p.glass.copy(alpha = 0.56f),
            surfaceContainerHigh = p.glass.copy(alpha = 0.72f),
            surfaceContainerHighest = p.glass,
            outline = p.highlight.copy(alpha = 0.34f),
            outlineVariant = p.highlight.copy(alpha = 0.18f),
            error = Color(0xFFFF9D9D), onError = Color(0xFF351010)
        ),
        content = content
    )
}

@Composable
fun MonoCard(modifier: Modifier = Modifier, onClick: (() -> Unit)? = null, content: @Composable ColumnScope.() -> Unit) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if (pressed && onClick != null) 0.975f else 1f, spring(dampingRatio = 0.68f, stiffness = 520f), label = "glass-card-press")
    val shape = RoundedCornerShape(28.dp)
    Column(
        modifier = modifier.fillMaxWidth()
            .graphicsLayer { scaleX = scale; scaleY = scale }
            .shadow(18.dp, shape, ambientColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.10f), spotColor = Color.Black.copy(alpha = 0.28f))
            .clip(shape)
            .background(Brush.verticalGradient(listOf(
                MaterialTheme.colorScheme.surfaceContainerHigh.copy(alpha = 0.78f),
                MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.58f),
                MaterialTheme.colorScheme.surfaceContainerLow.copy(alpha = 0.50f)
            )))
            .border(1.dp, Brush.verticalGradient(listOf(
                MaterialTheme.colorScheme.secondary.copy(alpha = 0.34f),
                Color.White.copy(alpha = 0.07f),
                MaterialTheme.colorScheme.primary.copy(alpha = 0.12f)
            )), shape)
            .then(if (onClick != null) Modifier.clickable(interactionSource = interaction, indication = null, role = Role.Button, onClick = onClick) else Modifier)
            .padding(20.dp),
        content = content
    )
}

@Composable
internal fun WeatherGlow(code: Int, modifier: Modifier = Modifier) {
    val palette = weatherPalette(code)
    Box(
        modifier
            .size(320.dp)
            .blur(54.dp)
            .background(
                Brush.radialGradient(
                    colors = listOf(
                        palette.accent.copy(alpha = 0.30f),
                        palette.sky.copy(alpha = 0.20f),
                        Color.Transparent
                    )
                ),
                CircleShape
            )
    )
}

@Composable
fun Label(text: String) {
    Text(text.uppercase(), fontSize = 11.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.35.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

@Composable
fun Modifier.appear(index: Int): Modifier {
    var started by rememberSaveable { mutableStateOf(false) }
    val progress = remember { Animatable(if (started) 1f else 0f) }
    LaunchedEffect(Unit) {
        if (!started) {
            progress.animateTo(1f, tween(durationMillis = 360, delayMillis = (index.coerceAtLeast(0) * 55).coerceAtMost(220), easing = FastOutSlowInEasing))
            started = true
        }
    }
    return graphicsLayer { alpha = progress.value; translationY = (1f - progress.value) * 18.dp.toPx() }
}

@Composable
fun FloatingTabs(labels: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    if (labels.isEmpty()) return
    val haptic = LocalHapticFeedback.current
    val safeSelected = selected.coerceIn(labels.indices)
    val shape = CircleShape
    BoxWithConstraints(
        Modifier.navigationBarsPadding().padding(horizontal = Space.edge, vertical = Space.m).fillMaxWidth().height(64.dp)
            .shadow(18.dp, shape, ambientColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f))
            .clip(shape).background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.78f))
            .border(1.dp, MaterialTheme.colorScheme.secondary.copy(alpha = 0.25f), shape).padding(6.dp)
    ) {
        val segmentWidth = maxWidth / labels.size
        val indicatorX by animateDpAsState(segmentWidth * safeSelected, spring(dampingRatio = 0.78f, stiffness = 420f), label = "tab-indicator")
        Box(Modifier.offset(x = indicatorX).width(segmentWidth).fillMaxHeight().clip(CircleShape)
            .background(Brush.verticalGradient(listOf(MaterialTheme.colorScheme.secondary, MaterialTheme.colorScheme.primary))))
        Row(Modifier.fillMaxSize()) {
            labels.forEachIndexed { index, label ->
                Box(Modifier.weight(1f).fillMaxHeight().clip(CircleShape).clickable(
                    interactionSource = remember { MutableInteractionSource() }, indication = null, role = Role.Tab
                ) {
                    if (index != safeSelected) {
                        haptic.performHapticFeedback(HapticFeedbackType.SegmentTick)
                        onSelect(index)
                    }
                }, contentAlignment = Alignment.Center) {
                    Text(label, fontSize = 12.sp, fontWeight = FontWeight.SemiBold,
                        color = if (index == safeSelected) MaterialTheme.colorScheme.onPrimary else Muted)
                }
            }
        }
    }
}
