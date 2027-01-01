# Atmos — Native Android

This directory contains the native Android implementation of Atmos, built with Kotlin and Jetpack Compose. It is developed alongside the existing Flutter application in this same repository; the Flutter project remains untouched during migration.

## Architecture

- Kotlin + Jetpack Compose with Material 3 Expressive.
- ViewModels, Coroutines, and Flow with unidirectional state flow.
- Navigation 3.
- Ktor Client and Kotlin Serialization for Open-Meteo APIs.
- Room for weather/cache persistence and DataStore for preferences.
- Open-Meteo for forecast, air quality, and geocoding; attribution is required.
- No Rust, JNI, or custom backend.

The exact dependency versions are selected from stable, mutually compatible releases during implementation.

## Build

The Android module compiles against Android API 37. The CI workflow installs the Android 37.1 platform and Build Tools 37.0.0 required by the current AndroidX dependency set. The target SDK remains at 36 so compile-time compatibility is updated independently of runtime behavior opt-in.

The canonical build and APK delivery path is GitHub Actions:

- Workflow: `.github/workflows/kotlin-android-ci.yml`
- Debug and release APKs are published as workflow artifacts.
- Release signing is configured through GitHub Secrets. Never commit signing material to the repository.

For local builds with a compatible JDK and Android SDK:

```bash
gradle -p native-android assembleDebug
```

Debug APK output:

`native-android/app/build/outputs/apk/debug/app-debug.apk`

## Migration status

The current code is an initial scaffold, not a completed native migration. The authoritative phase plan, product-preservation inventory, acceptance gates, and working agreement are in [ROADMAP.md](../ROADMAP.md).

The first phase is not complete until GitHub Actions produces an installable APK and the user confirms that installation and in-place update work on a phone.
