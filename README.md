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
- Expanded Open-Meteo current, hourly, and daily weather variables, aligned to the selected location's current local hour.
- Air-quality forecast integration with pollutant concentrations, AQI, and region-dependent pollen data from CAMS.
- Dhaka coordinates as the initial fallback location.
- City search using the Open-Meteo Geocoding API.
- Device GPS location with runtime permission handling on Android.
- Weather refreshes automatically when the selected city or location changes.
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

1. Saved locations, settings, and local persistence.
2. Improved WMO weather condition icons and dynamic backgrounds.
3. Forecast charts, UV index, visibility, pressure, and air quality.
4. Weather maps and precipitation layers.
5. Sunrise, sunset, moon phases, and astronomy.
6. Notifications, accessibility, offline handling, and expanded tests.
7. CI builds and production deployment.

## Icon credits

Weather condition icons use the [Pulsar Gradient weather icon collection](https://icons8.com/icons/set/weather--style-pulsar-gradient) by [Icons8](https://icons8.com/). Icons are loaded from the collection's official image CDN. Review the [Icons8 license](https://icons8.com/vue-static/landings/pricing/icons8-license.pdf) before redistributing or publishing the app; attribution and usage terms depend on the account/license used. Review the [Icons8 license](https://icons8.com/vue-static/landings/pricing/icons8-license.pdf) before redistributing or publishing the app; attribution and usage terms depend on the account/license used.

## Data

Weather forecasts are retrieved from [Open-Meteo](https://open-meteo.com/). Review its applicable terms and attribution requirements before public or commercial distribution.
