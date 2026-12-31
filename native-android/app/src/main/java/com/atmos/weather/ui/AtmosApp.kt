package com.atmos.weather.ui

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Air
import androidx.compose.material.icons.rounded.Cloud
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.material.icons.rounded.WbSunny
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private enum class AtmosTab(val label: String) {
    Weather("Weather"), Radar("Radar"), SunMoon("Sun & Moon")
}

@Composable
fun AtmosApp() {
    var selectedTab by remember { mutableIntStateOf(0) }
    val colors = MaterialTheme.colorScheme

    Scaffold(
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        containerColor = colors.background,
        bottomBar = {
            NavigationBar(
                containerColor = colors.surface.copy(alpha = 0.96f),
                tonalElevation = 0.dp
            ) {
                AtmosTab.entries.forEachIndexed { index, tab ->
                    val icon = when (tab) {
                        AtmosTab.Weather -> Icons.Rounded.Cloud
                        AtmosTab.Radar -> Icons.Rounded.WaterDrop
                        AtmosTab.SunMoon -> Icons.Rounded.WbSunny
                    }
                    NavigationBarItem(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        icon = { Icon(icon, contentDescription = null) },
                        label = { Text(tab.label) },
                        colors = NavigationBarItemDefaults.colors(
                            indicatorColor = colors.secondary.copy(alpha = 0.22f),
                            selectedIconColor = colors.primary,
                            selectedTextColor = colors.onSurface,
                            unselectedIconColor = colors.onSurfaceVariant,
                            unselectedTextColor = colors.onSurfaceVariant
                        )
                    )
                }
            }
        }
    ) { padding ->
        when (selectedTab) {
            0 -> WeatherHome(Modifier.padding(padding))
            1 -> PlaceholderScreen("Weather radar", "Interactive precipitation maps are coming in the radar migration.")
            else -> PlaceholderScreen("Sun & Moon", "Solar timing and lunar information are coming in the astronomy migration.")
        }
    }
}

@Composable
private fun WeatherHome(modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    val transition = rememberInfiniteTransition(label = "weather-atmosphere")
    val pulse by transition.animateFloat(
        initialValue = 0.94f,
        targetValue = 1.04f,
        animationSpec = infiniteRepeatable(
            animation = tween(4200, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "hero-pulse"
    )

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    listOf(colors.background, colors.surfaceVariant.copy(alpha = 0.58f), colors.background)
                )
            )
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 22.dp)
                .padding(top = 22.dp, bottom = 18.dp),
            horizontalAlignment = Alignment.Start
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text("YOUR WEATHER", fontSize = 10.sp, letterSpacing = 2.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(5.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Rounded.LocationOn, null, tint = colors.primary, modifier = Modifier.size(17.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("Dhaka, Bangladesh", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                    }
                }
                Surface(
                    shape = CircleShape,
                    color = colors.surface.copy(alpha = 0.88f),
                    modifier = Modifier.size(44.dp)
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(Icons.Rounded.Settings, contentDescription = "Settings", tint = colors.onSurfaceVariant)
                    }
                }
            }

            Spacer(Modifier.height(26.dp))

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .weight(1f)
                    .background(
                        Brush.radialGradient(
                            colors = listOf(colors.primary.copy(alpha = 0.20f), Color.Transparent),
                            radius = 560f
                        ),
                        RoundedCornerShape(36.dp)
                    ),
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("CURRENT CONDITIONS", fontSize = 10.sp, letterSpacing = 2.2.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(20.dp))
                    Box(contentAlignment = Alignment.Center) {
                        Box(
                            Modifier
                                .size(190.dp)
                                .scale(pulse)
                                .border(1.dp, colors.primary.copy(alpha = 0.12f), CircleShape)
                        )
                        Box(
                            Modifier
                                .size(148.dp)
                                .border(1.dp, colors.primary.copy(alpha = 0.18f), CircleShape)
                        )
                        Icon(Icons.Rounded.Cloud, null, tint = colors.primary, modifier = Modifier.size(92.dp))
                    }
                    Spacer(Modifier.height(12.dp))
                    Text("--°", fontSize = 76.sp, lineHeight = 82.sp, fontWeight = FontWeight.Light, letterSpacing = (-4).sp)
                    Text("Connect weather data", style = MaterialTheme.typography.titleMedium, color = colors.onSurfaceVariant)
                    Spacer(Modifier.height(8.dp))
                    Text("Live conditions will appear here", style = MaterialTheme.typography.bodySmall, color = colors.onSurfaceVariant.copy(alpha = 0.78f))
                }
            }

            Spacer(Modifier.height(20.dp))
            Text("WEATHER AT A GLANCE", fontSize = 10.sp, letterSpacing = 1.8.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.SemiBold)
            Spacer(Modifier.height(12.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                MetricCard("FEELS LIKE", "--°", Icons.Rounded.Air, Modifier.weight(1f))
                MetricCard("HUMIDITY", "--%", Icons.Rounded.WaterDrop, Modifier.weight(1f))
                MetricCard("UV INDEX", "--", Icons.Rounded.WbSunny, Modifier.weight(1f))
            }
        }
    }
}

@Composable
private fun MetricCard(label: String, value: String, icon: androidx.compose.ui.graphics.vector.ImageVector, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(22.dp),
        color = colors.surface.copy(alpha = 0.92f),
        tonalElevation = 1.dp
    ) {
        Column(Modifier.padding(horizontal = 12.dp, vertical = 14.dp)) {
            Icon(icon, null, tint = colors.primary, modifier = Modifier.size(18.dp))
            Spacer(Modifier.height(13.dp))
            Text(value, fontSize = 22.sp, fontWeight = FontWeight.SemiBold)
            Spacer(Modifier.height(4.dp))
            Text(label, fontSize = 9.sp, letterSpacing = 0.6.sp, color = colors.onSurfaceVariant, fontWeight = FontWeight.SemiBold, maxLines = 1)
        }
    }
}

@Composable
private fun PlaceholderScreen(title: String, description: String) {
    val colors = MaterialTheme.colorScheme
    Column(
        Modifier.fillMaxSize().background(colors.background).padding(24.dp),
        verticalArrangement = Arrangement.Center
    ) {
        Text(title, style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.SemiBold)
        Spacer(Modifier.height(10.dp))
        Text(description, style = MaterialTheme.typography.bodyLarge, color = colors.onSurfaceVariant)
    }
}
