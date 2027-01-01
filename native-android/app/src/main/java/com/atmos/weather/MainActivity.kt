package com.atmos.weather

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.lifecycle.ViewModelProvider
import com.atmos.weather.ui.AtmosApp
import com.atmos.weather.ui.WeatherViewModel
import com.atmos.weather.ui.theme.AtmosTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val model = ViewModelProvider(this)[WeatherViewModel::class.java]
        setContent { AtmosTheme { AtmosApp(model) } }
    }
}
