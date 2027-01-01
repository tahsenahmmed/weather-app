package com.atmos.weather.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
data class AirQualityResponse(
    val current: CurrentAirQuality,
    val hourly: HourlyAirQuality? = null
)

@Serializable
data class CurrentAirQuality(
    val time: String,
    @SerialName("european_aqi") val europeanAqi: Double? = null,
    @SerialName("us_aqi") val usAqi: Double? = null,
    @SerialName("pm2_5") val pm25: Double? = null,
    @SerialName("pm10") val pm10: Double? = null,
    @SerialName("carbon_monoxide") val carbonMonoxide: Double? = null,
    @SerialName("nitrogen_dioxide") val nitrogenDioxide: Double? = null,
    @SerialName("sulphur_dioxide") val sulphurDioxide: Double? = null,
    val ozone: Double? = null
)

@Serializable
data class HourlyAirQuality(
    val time: List<String>,
    @SerialName("european_aqi") val europeanAqi: List<Double?>? = null,
    @SerialName("us_aqi") val usAqi: List<Double?>? = null,
    @SerialName("pm2_5") val pm25: List<Double?>? = null,
    @SerialName("pm10") val pm10: List<Double?>? = null,
    @SerialName("carbon_monoxide") val carbonMonoxide: List<Double?>? = null,
    @SerialName("nitrogen_dioxide") val nitrogenDioxide: List<Double?>? = null,
    @SerialName("sulphur_dioxide") val sulphurDioxide: List<Double?>? = null,
    val ozone: List<Double?>? = null
)

enum class AirQualityLevel(val label: String) {
    GOOD("Good"),
    FAIR("Fair"),
    MODERATE("Moderate"),
    POOR("Poor"),
    VERY_POOR("Very poor"),
    EXTREMELY_POOR("Extremely poor")
}

fun airQualityLevel(usAqi: Double?): AirQualityLevel? = usAqi
    ?.takeIf { it.isFinite() && it >= 0.0 }
    ?.let { value ->
        when {
            value <= 50 -> AirQualityLevel.GOOD
            value <= 100 -> AirQualityLevel.FAIR
            value <= 150 -> AirQualityLevel.MODERATE
            value <= 200 -> AirQualityLevel.POOR
            value <= 300 -> AirQualityLevel.VERY_POOR
            else -> AirQualityLevel.EXTREMELY_POOR
        }
    }
