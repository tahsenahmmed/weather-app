# Atmos — Native Android

This is the native Android implementation of Atmos, built with Kotlin and Jetpack Compose.

## Architecture direction

- Kotlin + Jetpack Compose for the Android application and UI.
- ViewModel + unidirectional data flow for screen state.
- Coroutines and Flow for asynchronous work and observable data.
- Repository-based data layer, with Room for offline persistence and DataStore for preferences.
- MapLibre Native Android for radar maps.
- Rust via JNI only for measured compute-heavy workloads.

## Build

Requires JDK 17, Android SDK Platform 37, and Gradle 9.6.

```bash
gradle -p native-android assembleDebug
```

The debug APK is written to:

`native-android/app/build/outputs/apk/debug/app-debug.apk`

## Migration status

The initial native application shell and Compose design foundation are in place. Weather networking, persistence, location, radar, astronomy, settings, automated tests, and release signing are migrated in subsequent milestones.
