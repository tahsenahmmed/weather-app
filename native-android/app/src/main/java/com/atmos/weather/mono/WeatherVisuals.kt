package com.atmos.weather.mono

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import coil.compose.AsyncImage
import coil.request.ImageRequest

@Composable
internal fun WeatherIcon(code: Int, modifier: Modifier = Modifier) {
    val icon = when (code) {
        0, 1 -> "sun"
        2 -> "partly-cloudy-day"
        3, 45, 48 -> "cloud"
        in 51..67, in 80..82 -> "rain"
        in 71..77, 85, 86 -> "snow"
        in 95..99 -> "storm"
        else -> "sun"
    }
    AsyncImage(
        model = ImageRequest.Builder(LocalContext.current)
            .data("https://img.icons8.com/liquid-glass-color/100/$icon.png")
            .crossfade(true)
            .build(),
        contentDescription = "Weather condition illustration",
        contentScale = ContentScale.Fit,
        modifier = modifier.semantics { contentDescription = "Weather condition illustration" }
    )
}
