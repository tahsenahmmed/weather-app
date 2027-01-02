# Atmos Weather — React Native migration

This directory is the parallel React Native + TypeScript implementation of Atmos Weather. The existing Flutter/Dart application remains the production app until the replacement reaches feature parity and passes device testing.

## Stack

- Expo SDK 58 (stable baseline)
- React Native 0.88
- React 19.3
- TypeScript in strict mode

## Run locally

Use Node.js 22.13 or newer, then:

```bash
cd react-native
npm install
npx expo start
```

Open the project with a compatible Expo Go client or an Expo development build. For a native Android build after installing the Android toolchain:

```bash
npm run android
```

## Migration rules

1. Port one feature at a time; do not remove the Flutter implementation during migration.
2. Keep weather-domain behavior and API contracts compatible with the existing app.
3. Preserve the AMOLED-black dark canvas and fully opaque, weather-reactive Material surfaces.
4. Profile scrolling and touch interactions on a midrange Android device before adding complex effects.
5. Keep Rust weather simulation logic reusable through a future React Native native module; do not rewrite it without a measured reason.
6. React Bits is a web React component library. Its DOM/CSS/WebGL components are not directly compatible with React Native. Recreate selected interaction patterns using native primitives and React Native animation/rendering libraries rather than embedding a WebView in the scrolling weather screen.
7. Do not copy React Bits component source into this native app without checking its MIT + Commons Clause terms. This migration currently uses original React Native components and design tokens.

## Current status

- [x] Parallel Expo/React Native workspace
- [x] Strict TypeScript setup
- [x] Initial AMOLED weather home screen with opaque weather-colored surfaces
- [x] Reusable forecast card and weather palette
- [x] Port caching and multi-unit conversion
- [x] Port settings, themes, and haptics
- [ ] Port radar and map experience
- [x] Add shared weather state provider for snapshot, location, appearance, units, and refresh
- [x] Add native bottom tabs for Weather and Sun & Moon
- [x] Move Settings and Forecast Details to native stack routes
- [ ] Port sun/moon visualizations and weather effects
- [x] Add CI; automated domain tests remain
- [ ] Profile on Samsung Galaxy A16 and OnePlus Pad Lite
- [ ] Reach feature parity before production cutover
