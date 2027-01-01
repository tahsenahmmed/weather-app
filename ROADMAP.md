# Atmos — Native Android Rebuild Roadmap

## Direction

The active product is a native Android application in the existing repository and `kotlin-migration` branch. Flutter, React Native, and Rust implementations are no longer part of the active source tree. Git history is retained.

- Primary language: Kotlin.
- UI: Jetpack Compose and Material 3 Expressive.
- Architecture: feature-oriented, unidirectional state, ViewModels, Coroutines/Flow, repository/data-source boundaries.
- Networking: Ktor and Kotlin Serialization.
- Weather provider: Open-Meteo for forecast, air quality, and city search.
- Reverse geocoding: OpenStreetMap Nominatim, respecting its usage policy.
- Persistence: retain the proven cache and saved-location behavior while moving it to appropriate native persistence.
- No custom server is required for the current product; the provider APIs are the backend boundary.
- No haptic feedback.

## Product and visual hierarchy

1. Current temperature is the dominant home-screen element.
2. Condition and concise weather summary support the temperature.
3. Hourly and daily forecasts, feels-like temperature, humidity, wind, precipitation, and sunrise/sunset follow.
4. AQI and pollutant details remain important but secondary; UV is not the hero.
5. Use the supplied Material 3 Expressive community Figma file as the intended visual reference. Exact Figma token extraction has not been completed; do not claim otherwise.
6. Use weather-responsive color/lighting, strong contrast, opaque readable surfaces, expressive shapes and typography, and purposeful motion. Avoid decorative overload and constant animation.

## Build method: vertical feature slices

Do not finish all backend work first and postpone visuals. Each slice includes the screen, API/data contract, repository behavior, state/loading/error handling, and tests together.

### Slice 0 — clean foundation (in progress)

- Remove legacy app stacks and stale migration scaffolding.
- Establish the Android-only app shell and stable CI.
- Separate app shell, design system, features, domain models, and data providers.
- Keep existing API contracts, useful model logic, cache behavior, and tests as references during refactoring.
- Confirm the Android project builds after the reset.

### Slice 1 — Home weather (current implementation started)

- Large current-temperature hero and condition summary.
- Current weather metrics and hourly forecast.
- Open-Meteo forecast integration, timezone-aware values, loading/error/retry behavior, and cached fallback.
- Weather-responsive visual treatment and responsive layout.
- Unit tests for parsing, weather codes, units, and forecast selection.

### Slice 2 — Forecast and weather details

- Seven-day forecast and detailed hourly view.
- Precipitation probability/timeline, wind, UV, visibility, pressure, humidity, dew point, sunrise/sunset.
- Clear empty, stale, offline, and refresh states.

### Slice 3 — Location and preferences

- Permission-aware device location and reverse geocoding.
- City search, saved locations, selected-location persistence.
- Temperature, wind, pressure, and visibility units; theme and accessibility preferences.
- No haptic settings or haptic behavior.

### Slice 4 — Air quality

- Current AQI, pollutant concentrations, and hourly trend.
- AQI remains independently loaded so its failure never blocks the weather forecast.
- Explain AQI scale and data freshness.

### Slice 5 — Astronomy and radar

- Sunrise/sunset and moon/astronomy presentation.
- Radar only after a live data provider, licensing, attribution, and caching strategy are verified. Never label forecast precipitation as live radar.

### Slice 6 — release quality

- Accessibility, reduced-motion behavior, localization readiness, performance, memory, and battery checks.
- Android lint, unit tests, debug/release APKs, and verified GitHub artifacts.
- Physical-device testing must be reported separately from CI results.

## Working rules

- Keep all work in `tahsenahmmed/weather-app`; do not create another repository.
- Keep the existing branch and PR workflow.
- Develop visuals and data together in small reviewable commits.
- Verify CI after each meaningful batch and report exact evidence.
- Never claim a feature works without a build, automated test, or device test that supports the claim.
- Do not claim physical-device testing unless it was actually performed.
- Append a dated update to the existing Notion continuity page after every meaningful implementation batch.
