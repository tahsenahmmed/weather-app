# Atmos — Native Android

This directory contains the in-progress native Android implementation of Atmos, built with Kotlin and Jetpack Compose. It lives alongside the existing Flutter application in this same repository. Flutter remains the read-only product and design reference until the migration audit and acceptance checks are complete.

## Current implementation status

The native app is an early scaffold, not feature parity with Flutter.

- Kotlin + Jetpack Compose with a basic Material 3 weather dashboard.
- Open-Meteo forecast requests use Ktor Client and Kotlin Serialization, with bounded request/connect/socket timeouts and non-success HTTP response handling.
- The latest successful forecast is persisted locally per coordinate pair. Cached conditions appear while a refresh runs and remain visible when the network request fails; corrupt cache entries are safely ignored.
- Weather response parsing, WMO weather-code mapping, request parameters, response decoding, and server-error handling have unit-test coverage.
- Top-level Weather, Radar, and Sun & Moon destinations now use Navigation 3 (stable 1.2.2), with saveable entry state and ViewModel-store decorators.
- City search uses Open-Meteo Geocoding; users can choose a city, save up to 12 locations, and remove saved entries.
- Device-location selection requests runtime coarse/fine permission and retrieves a location from Android's enabled network/GPS providers. A reverse-geocoded place name and persistent follow-device mode are not implemented yet.
- Weather refresh and city-search requests are canceled when superseded; city search is debounced to avoid unnecessary requests and stale results.
- Current air quality now loads independently from the weather forecast through Open-Meteo Air Quality. The dashboard displays US and European AQI plus PM2.5, PM10, ozone, nitrogen dioxide, sulfur dioxide, and carbon monoxide; pollutant/API failures are isolated from forecast loading. AQI classification and API parsing have unit tests.
- Current weather now requests and displays dew point, cloud cover, mean sea-level pressure, visibility, wind direction, and wind gusts alongside temperature, humidity, and wind speed. Newly added response fields are nullable so older cached forecasts remain readable; API tests cover the expanded request and decoding.
- Room persistence, DataStore preferences, and the remaining Flutter feature inventory have not yet been migrated. The forecast and saved-location stores currently use private app preferences as interim persistence layers.
- Radar and Sun & Moon are placeholders; they are not working product screens.

The intended architecture and migration acceptance gates are documented in [ROADMAP.md](../ROADMAP.md). Do not infer that a listed target technology or feature is already implemented.

## Build and APK delivery

The Android module currently compiles against Android API 36, targets API 36, and uses Java 17. The GitHub Actions workflow installs Android platform 36 and Build Tools 36.0.0.

Canonical workflow: [Atmos Kotlin Android CI](https://github.com/tahsenahmmed/weather-app/actions/workflows/kotlin-android-ci.yml)

The workflow runs Android lint, unit tests, and debug/release APK builds, then uploads both APKs as the `atmos-kotlin-android-apks` artifact. Artifacts are temporary and expire according to GitHub Actions retention settings.

Latest verified location-feature run: [Run #90](https://github.com/tahsenahmmed/weather-app/actions/runs/53098402700) passed Android lint, unit tests, debug APK build, release APK build, and APK artifact upload. Air-quality and expanded weather-metric changes are awaiting their own CI verification.

Release signing must use GitHub Secrets. Never commit keystores, passwords, signing keys, or other credentials.

For local builds with a compatible JDK and Android SDK:

```bash
gradle -p native-android assembleDebug
gradle -p native-android assembleRelease
```

Debug APK output:

`native-android/app/build/outputs/apk/debug/app-debug.apk`

Release APK output:

`native-android/app/build/outputs/apk/release/app-release-unsigned.apk`

## Migration status

CI success verifies the configured static checks, unit tests, and APK builds. The latest location-selection changes have a confirmed passing CI result. CI does not establish device installation, runtime correctness, release signing, or feature parity.

Phase 1 is not complete until the Flutter source audit is finished, the native architecture is brought in line with the roadmap, and the user confirms installation and update behavior on a phone.
