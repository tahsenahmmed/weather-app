package com.atmos.weather.mono

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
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

private val Ink = Color(0xFFF4F4F4)
private val Muted = Color(0xFFA3A3A3)
private val CanvasBlack = Color(0xFF000000)
private val RaisedBlack = Color(0xFF171717)
private val SelectedBlack = Color(0xFFF2F2F2)

@Composable
fun MonoTheme(content: @Composable () -> Unit) {
    // Atmos is intentionally always dark. It must not inherit the system light theme.
    val colors = darkColorScheme(
        primary = SelectedBlack,
        onPrimary = CanvasBlack,
        secondary = Ink,
        onSecondary = CanvasBlack,
        background = CanvasBlack,
        onBackground = Ink,
        surface = CanvasBlack,
        onSurface = Ink,
        surfaceVariant = RaisedBlack,
        onSurfaceVariant = Muted,
        surfaceContainerLowest = CanvasBlack,
        surfaceContainerLow = RaisedBlack,
        surfaceContainer = RaisedBlack,
        surfaceContainerHigh = Color(0xFF202020),
        surfaceContainerHighest = Color(0xFF292929),
        outline = Color(0xFF555555),
        outlineVariant = Color(0xFF333333),
        error = Ink,
        onError = CanvasBlack
    )
    MaterialTheme(colorScheme = colors, content = content)
}

@Composable
fun MonoCard(
    modifier: Modifier = Modifier,
    onClick: (() -> Unit)? = null,
    content: @Composable ColumnScope.() -> Unit
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(
        targetValue = if (pressed && onClick != null) 0.975f else 1f,
        animationSpec = spring(dampingRatio = 0.68f, stiffness = 520f),
        label = "mono-card-press"
    )
    Column(
        modifier = modifier
            .fillMaxWidth()
            .graphicsLayer { scaleX = scale; scaleY = scale }
            .clip(RoundedCornerShape(28.dp))
            .background(MaterialTheme.colorScheme.surfaceContainer)
            .then(
                if (onClick != null) Modifier.clickable(
                    interactionSource = interaction,
                    indication = null,
                    role = Role.Button,
                    onClick = onClick
                ) else Modifier
            )
            .padding(20.dp),
        content = content
    )
}

@Composable
fun Label(text: String) {
    Text(
        text = text.uppercase(),
        fontSize = 11.sp,
        fontWeight = FontWeight.Bold,
        letterSpacing = 1.35.sp,
        color = MaterialTheme.colorScheme.onSurfaceVariant
    )
}

/** A restrained one-time entrance; no continuously running animation. */
@Composable
fun Modifier.appear(index: Int): Modifier {
    var started by rememberSaveable { mutableStateOf(false) }
    val progress = remember { Animatable(if (started) 1f else 0f) }
    LaunchedEffect(Unit) {
        if (!started) {
            progress.animateTo(
                1f,
                tween(
                    durationMillis = 360,
                    delayMillis = (index.coerceAtLeast(0) * 55).coerceAtMost(220),
                    easing = FastOutSlowInEasing
                )
            )
            started = true
        }
    }
    return graphicsLayer {
        alpha = progress.value
        translationY = (1f - progress.value) * 18.dp.toPx()
    }
}

@Composable
fun FloatingTabs(labels: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    if (labels.isEmpty()) return
    val haptic = LocalHapticFeedback.current
    val safeSelected = selected.coerceIn(labels.indices)
    BoxWithConstraints(
        Modifier
            .navigationBarsPadding()
            .padding(horizontal = Space.edge, vertical = Space.m)
            .fillMaxWidth()
            .height(64.dp)
            .clip(CircleShape)
            .background(RaisedBlack)
            .padding(6.dp)
    ) {
        val segmentWidth = maxWidth / labels.size
        val indicatorX by animateDpAsState(
            targetValue = segmentWidth * safeSelected,
            animationSpec = spring(dampingRatio = 0.78f, stiffness = 420f),
            label = "tab-indicator"
        )
        Box(
            Modifier
                .offset(x = indicatorX)
                .width(segmentWidth)
                .fillMaxHeight()
                .clip(CircleShape)
                .background(SelectedBlack)
        )
        Row(Modifier.fillMaxSize()) {
            labels.forEachIndexed { index, label ->
                Box(
                    Modifier
                        .weight(1f)
                        .fillMaxHeight()
                        .clip(CircleShape)
                        .clickable(
                            interactionSource = remember { MutableInteractionSource() },
                            indication = null,
                            role = Role.Tab
                        ) {
                            if (index != safeSelected) {
                                haptic.performHapticFeedback(HapticFeedbackType.SegmentTick)
                                onSelect(index)
                            }
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = label,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = if (index == safeSelected) CanvasBlack else Muted
                    )
                }
            }
        }
    }
}
