# Atmos Native Android Migration Roadmap

## Authority and scope

This document is the source of truth for the native Android migration.

- Keep all work in the existing `tahsenahmmed/weather-app` repository.
- Develop the Kotlin application in `native-android/`, separate from the existing Flutter application.
- Kotlin is the authoritative future application and may be rewritten from the ground up; the existing Kotlin scaffold is disposable.
- The Flutter project is retained as a read-only product/design reference while its complete feature inventory and visual language are audited. The user has authorized removal or replacement of obsolete legacy files when they are no longer needed; do not delete the Flutter reference before the audit and migration acceptance checks are complete.
- Build a native Android application with Kotlin and Jetpack Compose.
- No Rust, JNI, custom backend, or backend-dependent services.
- Use GitHub and GitHub Actions as the development and APK delivery path.
- Work in small, reviewable changes. Complete one phase, report evidence and limitations, and wait for approval before starting the next phase.
- Do not describe a feature as working unless a build, automated test, or device test provides evidence for that claim.

## Design direction — Flutter is the visual source of truth

- Do not use the React Native branch or its UI as the design reference. The React Native visual direction is out of scope for the Kotlin app.
- Use the existing Flutter application's actual screens, visual language, layout decisions, weather-responsive styling, and interaction patterns as the primary design reference. Inspect the Flutter source and screenshots where available; do not blindly copy implementation details.
- Rebuild the experience natively in Jetpack Compose and integrate it deeply with Material 3 Expressive (M3E): expressive components, typography, shapes, color roles, motion, and platform behavior should feel cohesive rather than like a Flutter screen mechanically translated into Compose.
- Improve the Flutter design where native Android and M3E offer a clearer, more polished, accessible, or performant solution. Preserve the recognizable Atmos identity and the useful visual decisions already made in Flutter.
- Retain the established direction: muted weather-influenced backgrounds rather than default pure black, weather-derived accents, opaque readable surfaces, strong contrast, and a refined translucent floating navigation treatment where appropriate.
- Design and implementation should be native-first. Do not reproduce React Native-specific components, styling conventions, or navigation behavior.

## Existing product inventory — preservation baseline

This is the initial inventory confirmed from the existing Flutter source and repository documentation. Phase 1 must finish a full screen-by-screen and feature-by-feature audit before implementation scope is frozen. Anything not yet verified must be added to this list before the migration is considered complete.

### Confirmed weather and location capabilities

- Open-Meteo forecast integration for current conditions, hourly forecasts, and seven-day daily forecasts.
- Weather variables include temperature, feels-like temperature, humidity, dew point, precipitation, rain, showers, snowfall, precipitation probability, cloud cover, visibility, pressure, UV index, wind speed/direction/gusts, sunrise, and sunset.
- Weather codes mapped to clear, cloudy, fog, drizzle, rain, snow, and thunderstorm descriptions.
- City search using Open-Meteo Geocoding.
- Device GPS location with runtime permission handling and reverse geocoding.
- Saved selected city and GPS-following mode across launches.
- Saved locations and swipe navigation between saved cities.
- Dhaka as the fallback location when no saved/GPS location is available.
- Automatic weather refresh on location changes, pull-to-refresh, and foreground return after an extended absence.
- Location-specific local timezone and alignment of hourly forecasts to the current local hour.

### Confirmed air-quality capabilities

- Open-Meteo Air Quality integration.
- Current and hourly PM10, PM2.5, carbon monoxide, nitrogen dioxide, sulphur dioxide, ozone, European AQI, and US AQI.
- Air-quality data is supplementary: an AQI endpoint failure must not prevent the main forecast from loading.
- Region-dependent pollen data is documented in the repository's product summary and must be verified during the detailed audit.

### Confirmed data reliability and preferences

- Persistent per-location weather cache with a six-hour age limit.
- Cached forecast displayed immediately while fresh data is fetched in the background.
- Retry/backoff for transient forecast network failures.
- Preserve stale data when refresh fails.
- Loading, error, retry, and pull-to-refresh states.
- Metric/imperial unit preference and temperature, wind, precipitation, pressure, and visibility formatting.
- Light/dark/system theme preference.
- Haptic strength preference and centralized interaction feedback.

### Confirmed UI, motion, and platform behavior

- Responsive dashboard with a wider layout for larger screens.
- Current-weather hero, hourly and daily forecast surfaces, weather alerts/warnings, and precipitation timeline are present in the home-screen implementation.
- Weather-reactive accent palette and expressive visual components.
- Custom rain fragment shader and a native particle bridge are present in the Flutter codebase; exact effect coverage and fallback behavior require audit.
- Animated weather theme transitions, hero collapse/snap behavior, entrance motion, and scroll interactions.
- Haptic feedback for selected interactions.
- Android edge-to-edge system bars and runtime location permissions.
- Weather icon collection attribution/licensing requirements are documented in the root README.

### Features requiring a deeper source audit

The initial repository documentation lists or the home screen imports additional surfaces and capabilities. Phase 1 must inspect their implementation and record exact behavior, settings, edge cases, and data sources before porting:
- Radar screen, map layers, and precipitation overlays.
- Air-quality card details and any pollen presentation.
- Detailed weather page and all metric cards/charts.
- Astronomy, moon phase, and sun-related content.
- Weather alerts and severe-weather messaging.
- City search, saved-location management, and settings screens.
- Any notifications, widgets, onboarding, accessibility controls, or other screens found in the full repository.

No item in the deeper-audit list should be assumed implemented solely because it is imported or mentioned in a roadmap.

## Rewrite authorization

The user has explicitly authorized a full Kotlin-first rewrite, including replacing the current Android scaffold and removing obsolete legacy code/files when safe. Do not preserve old architecture merely to minimize code churn. Keep changes buildable and reviewable, preserve the existing repository, and retain the Flutter source until its feature and design audit is complete. The Kotlin application is the only target for new product implementation.

## Technology decisions

- Kotlin and Jetpack Compose.
- Material 3, using the latest stable compatible release at implementation time; adopt Material 3 Expressive APIs including `MaterialExpressiveTheme` and an expressive motion scheme where available in the stable dependency set.
- Kotlin Coroutines and Flow.
- ViewModels with unidirectional state flow.
- Navigation 3.
- Ktor Client for networking.
- Kotlin Serialization for API and persisted model serialization.
- Room for structured local weather/cache data.
- DataStore for user preferences.
- Open-Meteo for weather, air quality, and city geocoding, with required attribution.
- MapLibre Native only when the radar phase has a verified, suitable data source and acceptable terms.
- No Rust or JNI.
- No custom backend.

Dependency versions must be verified against stable releases and compatibility requirements when each phase is implemented. Do not blindly pin a version from this document.

## Phase 1 — foundation, repository audit, and installable APK

1. Audit the complete existing Flutter product and record every implemented screen, feature, preference, data field, interaction, and edge case in the preservation checklist.
2. Inspect the current Kotlin scaffold and correct it to the agreed architecture and dependency stack. In particular, use Ktor, Kotlin Serialization, Navigation 3, and Material 3 Expressive rather than treating the current Retrofit/Gson/navigation scaffold as final.
3. Establish clean package/module boundaries and a maintainable Compose app foundation.
4. Configure GitHub Actions to run formatting/static checks, unit tests, and debug/release APK builds.
5. Configure release signing through GitHub Secrets. Never commit keystores, passwords, signing keys, or other credentials. Document secure backup and recovery of the signing identity.
6. Keep the Flutter application untouched.
7. Publish installable APK artifacts from GitHub Actions.

**Phase 1 completion gate:** the project builds successfully in GitHub Actions, the debug APK installs on the user's phone, and a subsequent APK can update that installation without uninstalling it. Do not claim the gate is complete until the user confirms the install/update test. If signing secrets are not configured, report the limitation and provide exact setup steps rather than pretending a signed release exists.

## Phase 2 — weather data, location, and persistence

- Implement typed Open-Meteo clients for forecast, air quality, and geocoding with Ktor and Kotlin Serialization.
- Implement location permission handling, GPS acquisition, reverse geocoding, city search, selected location, and saved locations.
- Implement current, hourly, and seven-day forecast models, air quality and pollutant data, timezone-aware date/time handling, and all required weather variables from the preservation audit.
- Implement Room-backed forecast caching and DataStore preferences.
- Show valid cached data immediately, then refresh in the background.
- Preserve usable stale data on network errors and provide clear loading, retry, and offline states.
- Add unit tests for weather-code mapping, unit conversions, timezone boundaries/DST, cache age and invalidation, serialization, and offline/error behavior.

## Phase 3 — complete core product screens

- Current weather dashboard and responsive tablet layouts.
- Hourly and daily forecast views, including all verified existing forecast details.
- Air-quality dashboard with AQI scales, pollutant concentrations, and verified pollen support where applicable.
- UV, visibility, pressure, wind, precipitation, sunrise/sunset, and other verified detail metrics.
- Saved locations, city search, location mode, settings, theme, units, and haptic preferences.
- Pull-to-refresh, automatic refresh behavior, accessibility semantics, and empty/loading/error/offline states.
- Preserve every feature in the Phase 1 audit unless a deliberate removal is explicitly approved.

## Phase 4 — visual design and motion

- Weather-responsive, muted background colors rather than defaulting to pure black; preserve strong contrast and opaque, clearly separated surfaces.
- Weather-derived accent colors with calm, low-saturation supporting tones.
- Wallpaper-derived dynamic color where supported, with a coherent fallback palette.
- Expressive typography, shapes, Material 3 Expressive components, and a polished translucent floating navigation treatment where appropriate.
- Smooth spring-based motion and meaningful shared-element/card-to-detail transitions.
- Predictive back navigation and restrained, purposeful haptics.
- Keep one primary attention-grabbing animation per screen; avoid competing motion.
- Respect system reduced-motion preferences and stop or pause animations when their content is not visible.
- Maintain performance on mid-range hardware; avoid expensive continuous recomposition or unnecessary GPU work.

## Phase 5 — weather effects and radar

- Build weather-responsive scenes for rain, snow, clouds, fog, and storms.
- Use AGSL shaders on Android 13+ where they materially improve the result, with performant fallbacks for older supported Android versions.
- Profile effects on representative mid-range hardware and include reduced-motion/low-power behavior.
- Add MapLibre radar only after verifying a live radar data provider, licensing, attribution, caching, and usage terms. Do not fabricate radar data or imply that forecast precipitation is live radar.

## Phase 6 — release quality and delivery

- Test startup time, scrolling, memory, battery use, background behavior, and network failure recovery on a representative mid-range Android device.
- Add a Glance home-screen widget if it can be maintained reliably without compromising core stability.
- Complete accessibility, localization readiness, app metadata, privacy/data-source disclosures, and README documentation.
- Produce a signed release APK (and AAB if appropriate) through GitHub Actions and publish a GitHub Release.
- Keep Flutter available until the native application has passed the agreed migration and release checks; do not delete or rewrite the Flutter project as part of these phases.

## Working agreement and reporting

For each change:
1. State the exact scope before implementation.
2. Make a small, reviewable commit or PR update.
3. Run the relevant automated checks and inspect the GitHub Actions result.
4. Report what changed, what was tested, what was not tested, and any known limitation.
5. Give the exact steps to obtain and install the APK from GitHub Actions.
6. Do not begin the next phase until the user approves the completed phase.

Never claim that an APK installs, updates, or performs correctly on a physical device unless that specific device test was actually completed. CI success is evidence of a build, not evidence of device behavior.
