package com.atmos.weather.ui

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import kotlin.math.PI
import kotlin.math.sin

/**
 * A restrained, monochrome weather scene. Conditions change the motion and
 * geometry, never the palette. The scene is decorative and ignores input.
 */
@Composable
fun WeatherScene(
    weatherCode: Int,
    isDay: Boolean,
    modifier: Modifier = Modifier
) {
    val transition = rememberInfiniteTransition(label = "weather-scene")
    val drift by transition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(11_000, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "cloud-drift"
    )
    val fall by transition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(if (weatherCode in 71..86) 5_500 else 1_900, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "particle-fall"
    )
    val pulse by transition.animateFloat(
        initialValue = 0.12f,
        targetValue = 0.42f,
        animationSpec = infiniteRepeatable(
            animation = tween(2_400),
            repeatMode = RepeatMode.Reverse
        ),
        label = "ambient-pulse"
    )

    Canvas(modifier = modifier) {
        val w = size.width
        val h = size.height
        val white = Color.White
        val clear = weatherCode <= 1
        val partlyCloudy = weatherCode == 2
        val fog = weatherCode in 45..48
        val rain = weatherCode in 51..67 || weatherCode in 80..82
        val snow = weatherCode in 71..77 || weatherCode in 85..86
        val storm = weatherCode >= 95

        // A soft monochrome celestial halo gives the hero a sense of depth.
        if (clear || partlyCloudy) {
            val center = Offset(w * 0.78f, h * 0.19f)
            val radius = w * if (isDay) 0.24f else 0.19f
            drawCircle(white.copy(alpha = 0.025f), radius * 1.65f, center)
            drawCircle(white.copy(alpha = 0.035f), radius * 1.28f, center)
            drawCircle(
                white.copy(alpha = if (isDay) 0.075f else 0.045f),
                radius,
                center,
                style = Stroke(width = 1.2f)
            )
            drawArc(
                color = white.copy(alpha = 0.07f),
                startAngle = 205f,
                sweepAngle = 125f,
                useCenter = false,
                topLeft = Offset(center.x - radius * 1.45f, center.y - radius * 1.45f),
                size = Size(radius * 2.9f, radius * 2.9f),
                style = Stroke(width = 1f)
            )
            if (!isDay) {
                drawCircle(Color.Black, radius * 0.78f, center + Offset(radius * 0.34f, -radius * 0.22f))
            }
        }

        // Drifting cloud silhouettes are deliberately faint behind content.
        if (weatherCode >= 2) {
            val cloudAlpha = if (fog) 0.045f else 0.065f
            repeat(if (fog) 3 else 2) { index ->
                val baseX = ((drift * 0.42f + index * 0.61f) % 1.5f - 0.25f) * w
                val baseY = h * (0.17f + index * 0.12f)
                val cloud = Path().apply {
                    moveTo(baseX - w * 0.18f, baseY + h * 0.025f)
                    cubicTo(baseX - w * 0.18f, baseY - h * 0.035f, baseX - w * 0.08f, baseY - h * 0.055f, baseX - w * 0.025f, baseY - h * 0.025f)
                    cubicTo(baseX + w * 0.015f, baseY - h * 0.105f, baseX + w * 0.13f, baseY - h * 0.09f, baseX + w * 0.15f, baseY - h * 0.015f)
                    cubicTo(baseX + w * 0.25f, baseY - h * 0.005f, baseX + w * 0.26f, baseY + h * 0.055f, baseX + w * 0.17f, baseY + h * 0.065f)
                    lineTo(baseX - w * 0.13f, baseY + h * 0.065f)
                    cubicTo(baseX - w * 0.22f, baseY + h * 0.06f, baseX - w * 0.24f, baseY + h * 0.03f, baseX - w * 0.18f, baseY + h * 0.025f)
                    close()
                }
                drawPath(cloud, white.copy(alpha = cloudAlpha))
            }
        }

        if (rain || snow) {
            val count = if (snow) 22 else 30
            repeat(count) { index ->
                val x = w * (((index * 37) % 101) / 101f)
                val y = h * (((index * 29) / 101f + fall * (if (snow) 0.72f else 1.55f)) % 1f)
                if (snow) {
                    val radius = 1.1f + (index % 3) * 0.55f
                    drawCircle(white.copy(alpha = 0.12f + (index % 4) * 0.025f), radius, Offset(x, y))
                } else {
                    drawLine(
                        color = white.copy(alpha = 0.09f + (index % 4) * 0.018f),
                        start = Offset(x, y),
                        end = Offset(x - w * 0.008f, y + h * 0.025f),
                        strokeWidth = 1.1f,
                        cap = StrokeCap.Round
                    )
                }
            }
        }

        if (fog) {
            repeat(5) { index ->
                val y = h * (0.27f + index * 0.095f)
                val wave = sin((drift * 2.0 * PI + index).toFloat()) * w * 0.025f
                drawLine(
                    color = white.copy(alpha = 0.035f),
                    start = Offset(w * 0.08f + wave, y),
                    end = Offset(w * 0.92f + wave, y),
                    strokeWidth = h * 0.018f,
                    cap = StrokeCap.Round
                )
            }
        }

        if (storm) {
            val bolt = Path().apply {
                moveTo(w * 0.72f, h * 0.22f)
                lineTo(w * 0.65f, h * 0.31f)
                lineTo(w * 0.71f, h * 0.31f)
                lineTo(w * 0.62f, h * 0.43f)
            }
            drawPath(bolt, white.copy(alpha = pulse * 0.34f), style = Stroke(width = 2.2f, cap = StrokeCap.Round))
        }
    }
}
