# Atmos — Native Android

This directory contains the in-progress native Android implementation of Atmos, built with Kotlin and Jetpack Compose. It lives alongside the existing Flutter application in this same repository. Flutter remains the read-only product and design reference until the migration audit and acceptance checks are complete.

## Current implementation status

The native app is an early scaffold, not feature parity with Flutter.

- Kotlin + Jetpack Compose and a basic Material 3 weather dashboard.
- A basic Open-Meteo forecast request for the Dhaka fallback coordinates.
- Retrofit + Gson are still used by the scaffold; they are temporary and do not represent the agreed final networking architecture.
- Navigation is currently a simple in-screen tab switch, not Navigation 3.
- Room persistence, DataStore preferences, location search/GPS behavior, air quality, and the full Flutter feature inventory have not yet been migrated.

The intended architecture and migration acceptance gates are documented in [ROADMAP.md](../ROADMAP.md). Do not infer that a listed target technology or feature is already implemented.

## Build and APK delivery

The Android module currently compiles against Android API 36, targets API 36, and uses Java 17. The GitHub Actions workflow installs Android platform 36 and Build Tools 36.0.0.

Canonical workflow: [Atmos Kotlin Android CI](https://github.com/tahsenahmmed/weather-app/actions/workflows/kotlin-android-ci.yml)

The workflow runs Android lint, unit tests, and debug/release APK builds, then uploads both APKs as the `atmos-kotlin-android-apks` artifact. Artifacts are temporary and expire according to GitHub Actions retention settings. The first successful run after the SDK baseline correction is run #33.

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

CI run #33 passed all configured steps: Android lint, unit tests, debug APK build, release APK build, and artifact upload. This verifies the current scaffold's build pipeline; it does not establish device installation, runtime correctness, release signing, or feature parity.

Phase 1 is not complete until the Flutter source audit is finished, the native architecture is brought in line with the roadmap, and the user confirms installation and update behavior on a phone.
