# Atmos Weather

A cross-platform weather application built with Flutter and Dart for Android and Web.

## Product direction

- Apple Weather-inspired visual language with an original interface.
- Open-Meteo as the initial weather data provider.
- No custom backend in the initial release.
- Responsive layouts for mobile, tablet, and desktop web.

## Current implementation

- Flutter application shell and Material 3 dark theme.
- Riverpod state management.
- Open-Meteo current conditions, hourly forecast, and seven-day forecast.
- Dhaka coordinates as the initial fallback location.
- Loading, error, retry, and pull-to-refresh states.
- Responsive dashboard layout.

## Development

Install the Flutter SDK, then run:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

For Android:

```bash
flutter run
flutter build apk --release
```

For production web:

```bash
flutter build web --release
```

## Roadmap

1. Automatic location detection and city search.
2. Improved WMO weather condition icons and dynamic backgrounds.
3. Forecast charts, UV index, visibility, pressure, and air quality.
4. Weather maps and precipitation layers.
5. Sunrise, sunset, moon phases, and astronomy.
6. Saved locations, settings, and local persistence.
7. Notifications, accessibility, offline handling, and tests.
8. CI builds and production deployment.

## Data

Weather forecasts are retrieved from [Open-Meteo](https://open-meteo.com/). Review its applicable terms and attribution requirements before public or commercial distribution.
