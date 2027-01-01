# Atmos

Atmos is a native Android weather app built from a clean Kotlin foundation.

## Stack
- Kotlin
- Jetpack Compose
- Material 3
- Gradle Kotlin DSL

## Project
The Android application lives in `native-android/`.

## Build
Use a Java 17 environment and Android SDK 36:

```bash
gradle -p native-android :app:assembleDebug
gradle -p native-android :app:testDebugUnitTest
```

Atmos is being rebuilt feature by feature. Weather providers and data models will be introduced with their corresponding UI features, rather than carried over as legacy architecture.
