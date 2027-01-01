# Dart → Kotlin migration audit

**Target:** native Android app in `native-android/` using Kotlin, Jetpack Compose and Material 3 Expressive.  
**Working branch:** `kotlin-migration`  
**Rule:** Flutter is a read-only behavior/reference source until every item below is migrated, validated, and accepted. Do not delete Dart files or Flutter assets before the parity gate is complete.

## Source inventory

The current branch contains 24 Dart source/test files:

- `lib/main.dart`, `lib/app.dart`
- `lib/core/animation/weather_animation_resources.dart`
- `lib/core/feedback/app_haptics.dart`
- `lib/core/widgets/pixel_loading_indicator.dart`
- `lib/core/widgets/squiggly_loading_indicator.dart`
- `lib/features/home/data/rain_particle_bridge_native.dart`
- `lib/features/home/data/rain_particle_bridge_stub.dart`
- `lib/features/home/presentation/air_quality_card.dart`
- `lib/features/home/presentation/aqi_trend.dart`
- `lib/features/home/presentation/details_page.dart`
- `lib/features/home/presentation/expressive.dart`
- `lib/features/home/presentation/home_screen.dart` (175 KB; main screen and many composed details)
- `lib/features/home/presentation/ios_expand.dart`
- `lib/features/radar/presentation/radar_screen.dart` (43 KB)
- `lib/features/weather/application/weather_providers.dart`
- `lib/features/weather/data/geocoding_service.dart`
- `lib/features/weather/data/weather_cache.dart`
- `lib/features/weather/data/weather_location.dart`
- `lib/features/weather/data/weather_models.dart`
- `lib/features/weather/data/weather_service.dart`
- `test/weather_cache_test.dart`
- `test/weather_models_test.dart`
- `test/widget_test.dart`

Flutter project configuration and shader source must also be audited: `pubspec.yaml`, `analysis_options.yaml`, and `shaders/rain.frag`, plus any referenced images/fonts/assets and native FFI/Rust build inputs.

## Feature parity checklist

### Weather data, location and persistence
- [x] Open-Meteo current/hourly/daily forecast foundation.
- [x] Current AQI API foundation and pollutant values.
- [x] City search, saved locations, selected-city persistence, current GPS selection.
- [ ] Audit and migrate reverse geocoding and persistent follow-device/GPS mode.
- [ ] Match the full Flutter weather request/model fields, hourly alignment and daily details.
- [ ] Match cache schema, expiry behavior, coordinate precision, freshness metadata and stale/offline behavior.
- [ ] Preserve race cancellation, retry policy and independent air-quality failure behavior.
- [ ] Migrate all weather-unit/theme preferences without losing existing user settings.

### Weather home and forecast experience
- [x] Native current-weather hero, metrics, hourly and seven-day forecast foundation.
- [ ] Match collapsing/scroll-reactive hero and pull-to-refresh interaction.
- [ ] Match swipe navigation between saved locations and location header/search transition.
- [ ] Migrate the full settings sheet, theme mode, haptic strength and all preference behavior.
- [ ] Migrate rain timeline, weather warning/alert strip, and all current-weather detail fields.
- [ ] Migrate hourly temperature curve, forecast item interactions and hourly detail sheet.
- [ ] Migrate daily forecast detail sheet, metric grid and expanded forecast presentation.
- [ ] Match the Flutter screen's loading, error, offline, empty and permission-denied states.
- [ ] Audit and migrate custom weather scene behavior, rain shader/particle bridge, and graceful non-native fallback.
- [ ] Migrate rolling temperature, press feedback and reduced-motion behavior.

### Radar and map layers
- [ ] Verify provider availability, attribution, terms, frame age and zoom constraints before shipping.
- [ ] Migrate the interactive base map, current-location marker, rain tile overlay and frame timeline.
- [ ] Migrate playback, pause, previous/next frame, refresh and loading/error states.
- [ ] Migrate cloud, temperature, wind, humidity, UV and pressure model-grid overlays.
- [ ] Migrate nearest-location values, legends, units and explicit observed-vs-modelled labels.
- [ ] Validate map tile attribution and provider fallback behavior.

### Air quality and astronomy
- [x] Native current AQI and pollutant display foundation.
- [ ] Match the Flutter AQI category scales, health guidance, pollutant bands and timestamp.
- [ ] Migrate AQI hourly trend/peak chart.
- [x] Native Sun & Moon screen with sunrise/sunset, daylight arc and approximate lunar cycle.
- [ ] Match Flutter solar/lunar detail sheets, next-phase estimate, weekly UV chart and all edge cases.

### Shared UI, accessibility and tests
- [ ] Migrate Material 3 Expressive interaction behavior and custom expand/close transition where suitable.
- [ ] Migrate pixel and squiggly loading indicators or replace with approved native equivalents.
- [ ] Migrate haptic preference and strength mapping; respect system settings and reduced motion.
- [ ] Extract user-facing strings to Android resources and cover localization.
- [ ] Verify touch targets, TalkBack semantics, large font scale, light/dark and tablet layouts.
- [ ] Port Dart model/cache/widget tests into Kotlin unit/UI tests with equivalent edge cases.
- [ ] Audit Android manifest, permissions, FFI/native library, shader and packaging requirements.

## Migration acceptance gate

Dart source/config/assets can only be removed after:

1. Every checklist item is implemented or explicitly agreed as intentionally retired.
2. Kotlin tests cover migrated parsing, caching, state transitions, location, radar and forecast edge cases.
3. Android lint, unit tests, debug and release APK builds, and artifact upload all pass on the final migration head.
4. Runtime smoke testing on a physical Android device covers location permission, offline/cache behavior, forecast navigation, radar, theme/units and accessibility.
5. User confirms the native app is accepted as the replacement.

CI success alone is not proof of runtime behavior or feature parity. Until this gate is met, keep Flutter as a read-only reference and do not remove its source.
