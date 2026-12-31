//! Deterministic weather calculations for future native bindings.
//! This crate stays independent of React Native and platform APIs so it can
//! be tested on every CI runner before adding a JSI/TurboModule boundary.

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WeatherFamily {
    Clear,
    Cloud,
    Fog,
    Rain,
    Snow,
    Storm,
    Unknown,
}

/// Maps WMO weather codes to a stable presentation family.
pub fn weather_family(code: u16) -> WeatherFamily {
    match code {
        0 => WeatherFamily::Clear,
        1..=3 => WeatherFamily::Cloud,
        45 | 48 => WeatherFamily::Fog,
        51..=67 | 80..=82 => WeatherFamily::Rain,
        71..=77 | 85..=86 => WeatherFamily::Snow,
        95..=99 => WeatherFamily::Storm,
        _ => WeatherFamily::Unknown,
    }
}

/// Fraction of daylight elapsed, clamped to [0, 1]. Timestamps are Unix seconds.
pub fn daylight_progress(now: i64, sunrise: i64, sunset: i64) -> Option<f64> {
    if sunset <= sunrise {
        return None;
    }
    let progress = (now - sunrise) as f64 / (sunset - sunrise) as f64;
    Some(progress.clamp(0.0, 1.0))
}

/// Celsius to Fahrenheit without display rounding.
pub fn celsius_to_fahrenheit(celsius: f64) -> f64 {
    celsius.mul_add(9.0 / 5.0, 32.0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn classifies_wmo_weather_families() {
        assert_eq!(weather_family(0), WeatherFamily::Clear);
        assert_eq!(weather_family(3), WeatherFamily::Cloud);
        assert_eq!(weather_family(48), WeatherFamily::Fog);
        assert_eq!(weather_family(61), WeatherFamily::Rain);
        assert_eq!(weather_family(75), WeatherFamily::Snow);
        assert_eq!(weather_family(99), WeatherFamily::Storm);
        assert_eq!(weather_family(123), WeatherFamily::Unknown);
    }

    #[test]
    fn daylight_progress_is_clamped_and_validated() {
        assert_eq!(daylight_progress(5, 10, 20), Some(0.0));
        assert_eq!(daylight_progress(15, 10, 20), Some(0.5));
        assert_eq!(daylight_progress(25, 10, 20), Some(1.0));
        assert_eq!(daylight_progress(15, 20, 10), None);
        assert_eq!(daylight_progress(15, 10, 10), None);
    }

    #[test]
    fn converts_temperature() {
        assert!((celsius_to_fahrenheit(0.0) - 32.0).abs() < f64::EPSILON);
        assert!((celsius_to_fahrenheit(100.0) - 212.0).abs() < f64::EPSILON);
    }
}
