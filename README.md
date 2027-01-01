# Atmos — Native Android Weather

Atmos is being rebuilt as a native Android weather app using **Kotlin, Jetpack Compose, and Material 3 Expressive**.

## Product direction

- The current temperature is the primary visual hero; UV and other measurements remain supporting information.
- Weather-responsive color and lighting, expressive but readable surfaces, and restrained motion.
- No haptic feedback.
- Build each feature as one complete slice: interface, API/data integration, state, persistence where needed, and tests.
- No separate custom server is required for the current product. The Android app consumes documented weather and geocoding providers directly.

## Data sources

- [Open-Meteo Forecast API](https://open-meteo.com/en/docs) — current conditions, hourly and daily forecasts.
- [Open-Meteo Air Quality API](https://open-meteo.com/en/docs/air-quality-api) — AQI and pollutant concentrations.
- [Open-Meteo Geocoding API](https://open-meteo.com/en/docs/geocoding-api) — city search.
- [OpenStreetMap Nominatim](https://nominatim.org/release-docs/latest/api/Reverse/) — reverse geocoding, subject to its usage policy.

Dhaka is the initial fallback location. Weather cache and API behavior are implemented in the Kotlin data layer and are being integrated into the rebuilt screens. Preserve provider attribution and comply with each provider's terms.

## Repository layout

- `native-android/` — the sole application project.
- `docs/MU3E_IMPLEMENTATION_SPEC.md` — Atmos design implementation guide.
- `ROADMAP.md` — rebuild sequence and acceptance criteria.
- `.github/workflows/kotlin-android-ci.yml` — Android lint, tests, and APK builds.

Flutter, React Native, and Rust prototypes have been removed from the active branch. Git history remains available.

## Build and test

Install a compatible JDK and Android SDK, then run:

```bash
gradle -p native-android :app:lint
gradle -p native-android :app:testDebugUnitTest
gradle -p native-android :app:assembleDebug
gradle -p native-android :app:assembleRelease
```

GitHub Actions is the canonical CI and APK artifact delivery path. A successful CI build does not replace installation and testing on a physical device.
