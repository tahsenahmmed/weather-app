# Atmos — Material 3 Expressive Implementation Specification

**Status:** Working implementation specification  
**Design authority:** Google Material 3 Expressive (M3E), with the user's community Figma file as the intended visual reference.  
**Target:** Native Android, Kotlin + Jetpack Compose, in the existing `kotlin-migration` branch of `tahsenahmmed/weather-app`.

## 1. Purpose and authority

This document translates Google's M3 Expressive principles into concrete Atmos UI decisions. It is an implementation guide, not a claim that every component or token has already been extracted from the community Figma file.

Source hierarchy:
1. The supplied Figma community design system is the intended visual reference for component appearance and token values. Its full design context has not yet been retrieved because the Figma MCP call limit blocked inspection.
2. Official Material Design guidance defines the M3E principles and component behavior.
3. Official Android Developers / Compose documentation defines the native implementation path and API availability.
4. Atmos-specific choices below adapt the system to a weather product; they must not be misrepresented as official Google tokens.

## 2. Core design principles

M3 Expressive uses visual expression to improve hierarchy, recognition, usability and emotional clarity—not to decorate every surface.

Apply five levers deliberately:

| Lever | Atmos application | Avoid |
|---|---|---|
| Color | Weather-led accent and semantic status; tonal roles distinguish surfaces and priority | Random gradients, low-contrast text, color-only status |
| Shape | Stronger silhouette for the current-weather hero and selected navigation; consistent family for secondary cards | Giving every card a different arbitrary shape |
| Size | Temperature and primary action receive clear prominence; metrics remain compact | Enlarging every control or heading |
| Motion | Spring-based transitions for meaningful state changes and feedback | Constant motion, looping decoration, animation on every card |
| Containment | Group current conditions, hourly/daily forecasts and AQI into recognizable information families | Excessive nested cards and visual fragmentation |

**Product rule:** the weather information remains the hero. Expressiveness should make current conditions, important warnings and next actions easier to find.

## 3. Atmos visual hierarchy

### Primary layer
- Current location and location-switching affordance.
- Current weather condition, large temperature, and concise condition summary.
- One clearly prioritized action when applicable (refresh, location, alert details).
- Floating bottom navigation as the persistent primary navigation surface.

### Secondary layer
- Feels-like temperature and high-value current metrics.
- Hourly forecast and seven-day forecast.
- Sunrise/sunset and precipitation details when available.

### Tertiary layer
- Full metric breakdowns, pollutant details, metadata, secondary actions.
- Keep dense information readable and easy to scan; use progressive disclosure rather than making all details equally prominent.

## 4. Theme and token architecture

Use Compose `MaterialTheme` as the single source of component theme values:
- `ColorScheme`
- `Typography`
- `Shapes`

### Color roles
Define both light and dark schemes. Use semantic Material roles rather than scattering raw colors through composables.

| Role | Atmos use |
|---|---|
| primary / onPrimary | Main action and key selected states |
| primaryContainer / onPrimaryContainer | Prominent but less forceful action or selected container |
| secondary / secondaryContainer | Supporting actions and weather metric emphasis |
| tertiary / tertiaryContainer | Restrained secondary accent; do not compete with current conditions |
| background | Screen canvas |
| surface / onSurface | Main readable content surfaces |
| surfaceVariant / onSurfaceVariant | Secondary grouping and subdued content |
| outline / outlineVariant | Accessible boundaries and subtle separation |
| error / errorContainer | API, permission or location failure states |

Weather condition colors may influence the accent palette, but never override semantic warning/error meaning. Maintain contrast in both themes. Prefer opaque surfaces for information cards; translucency is reserved for carefully tested navigation or overlays and must not compromise legibility.

Existing baseline in `AtmosTheme.kt`: blue/teal-led light and dark schemes, opaque surface roles, and shape sizes of 8/14/20/28/36dp. These are current Atmos values, not asserted official M3E token values. Validate contrast and compare with the Figma source before treating them as final.

### Typography
- Use Material typography roles consistently (display for temperature, headline/title for section hierarchy, body for readings, label for units and metadata).
- Give the temperature visual prominence without making units, condition text or accessibility labels difficult to read.
- Avoid ad hoc font sizes and weights in every component. Define Atmos typography centrally once the Figma type scale is inspected.
- Use tabular numerals for changing numeric readings where practical to reduce visual jitter.

### Shapes
- Use the theme shape scale as the baseline.
- Reserve distinctive/asymmetric shapes for a small number of signature elements: weather hero, floating navigation container, and possibly a primary action.
- Use consistent medium/large shapes for forecast and metric containers.
- Use circular shapes for weather icon backplates or compact icon actions only where appropriate.
- Do not apply the same maximum rounding indiscriminately to all surfaces.

### Elevation and containment
- Prefer Material tonal elevation and surface roles for hierarchy.
- Use shadow sparingly and only when it clarifies layering.
- Avoid borders around every surface; use tonal contrast and spacing first.
- Avoid nesting multiple elevated cards inside one another.

## 5. Component inventory and Atmos mapping

Use native Material 3 components first. Before adopting newer expressive APIs, verify that the exact symbol exists in the app's resolved Material3 dependency and that its stability/experimental opt-in is understood.

| Component family | Atmos placement | Implementation direction |
|---|---|---|
| Buttons and icon buttons | Location, refresh, settings, forecast actions | Native Button / FilledTonalButton / TextButton / IconButton with clear emphasis hierarchy |
| Button groups / split buttons | Only where actions are genuinely related | Use if supported by resolved library; otherwise compose accessible native controls |
| FAB / extended FAB / FAB menu | A contextual primary action only when it is more important than inline actions | Avoid duplicating the navigation or refresh action |
| Cards | Current weather, metric groups, AQI, forecast group | Native Card / Surface with role-based colors, restrained shapes and content hierarchy |
| Chips | Unit filters, forecast filters, AQI labels, selected location state | Native Assist/Filter/Suggestion chips where semantically appropriate |
| Navigation bar | Weather, Radar, Sun & Moon (subject to feature audit) | Compact-device navigation; selected state must be clear |
| Navigation rail | Wider tablet layouts | Adaptive navigation on expanded width |
| App bars / top bars | Location and screen-level actions | Prefer appropriate Material top app bar behavior; don't duplicate title hierarchy |
| Progress indicators | Refresh/loading state | Use linear/circular progress with clear status; avoid indefinite decoration |
| Badges | Unread alerts or concise status | Only when a meaningful count/state exists |
| Sliders | Settings such as animation or display controls if required by audit | Show value/units and accessible semantics |
| Dialogs / sheets | City search, saved places, permissions explanation | Native dialog/bottom sheet patterns with focus and dismissal behavior |
| Menus | Overflow and secondary actions | Keep short and predictable |
| Carousel | Hourly forecast only if it improves touch exploration | Preserve visible time labels and avoid hidden critical data |
| Loading indicators | Initial loading and refresh | Use expressive indicator only if it communicates progress without distracting |

Do not add components simply because they are available in M3E. Each component needs a real product role.

## 6. Navigation and adaptive layout

### Phones
- Keep the three primary destinations in a bottom navigation bar when confirmed by the feature audit.
- The current inset/floating treatment is an Atmos design exploration, not a final Figma-verified component.
- Selected destination needs a strong, accessible selected state and clear icon/label relationship.
- Keep the navigation surface visually separated from scrolling content without a bright outline.
- Account for gesture navigation, system bars, IME, and edge-to-edge insets.

### Tablets and expanded windows
- Evaluate NavigationRail or an adaptive navigation suite rather than stretching the phone bottom bar.
- Use window size classes / adaptive layout decisions, not device-model checks.
- Reflow forecast and metric groups into columns only when there is enough width; preserve reading order and touch targets.

## 7. Motion specification

Motion should explain state changes and preserve continuity.

| Interaction | Desired behavior |
|---|---|
| Weather refresh | Subtle progress feedback; retain last successful data; animate changed readings only when the new value arrives |
| Temperature / condition change | Short, restrained content transition; avoid distracting number odometers unless tested |
| Tab change | Quick, consistent transition; preserve destination state where navigation architecture supports it |
| Forecast selection | Clear selected-state transition and optional content update |
| Expand/collapse details | Spring-like size/shape transition with stable content anchoring |
| Location switch | Clear loading/selection feedback; prevent stale location data from appearing as current |
| Error/retry | Calm state transition and actionable retry feedback |

Implementation constraints:
- Prefer Compose animation APIs and Material component motion where available.
- Use spring specs for spatial/state transitions when they improve continuity; use short tween specs for simple fades/color changes.
- Keep animations interruptible and driven by state, not manually chained delays.
- Avoid unnecessary infinite transitions, expensive blur, large particle systems and per-frame recomposition.
- Respect system animator duration scale / reduced-motion preferences. Provide a reduced-motion path for nonessential effects.
- Do not animate the same information simultaneously in multiple competing ways.
- Measure scrolling and frame performance on mid-range Android hardware before shipping complex effects.

## 8. Accessibility and quality gates

- Maintain WCAG-appropriate text contrast and visible state contrast in both themes.
- Never communicate AQI severity, weather warnings, or selection through color alone; include text/icon/semantics.
- Provide meaningful content descriptions for informative icons and no redundant descriptions for decorative icons.
- Preserve logical traversal and screen-reader reading order.
- Ensure touch targets meet Android accessibility guidance (normally at least 48dp).
- Support font scaling without clipped temperatures, cards, or navigation labels.
- Support light, dark and system theme consistently.
- Respect reduced motion and Android system animation settings.
- Validate edge-to-edge layouts, landscape, compact phones and tablet widths.
- Verify keyboard and IME behavior in city search.

## 9. Compose implementation conventions

- Keep design tokens in the theme package; do not duplicate raw color/shape constants in screens.
- Prefer Material3 composables for standard controls; create custom components only for a clear design-system gap.
- Separate stateless UI from ViewModel state and side effects.
- Use stable keys for lazy forecast collections.
- Keep expensive drawing, image decoding and animation work out of hot recomposition paths.
- Use previews for light/dark and representative font scales.
- Add UI tests for critical navigation, location selection, refresh and accessibility semantics where feasible.
- Do not introduce a new UI toolkit or architecture to implement visual styling.

### Dependency checkpoint
At the time this specification was written, the app declares Compose BOM `2025.12.00` and `androidx.compose.material3:material3` without an explicit version. Official AndroidX release documentation lists Material3 1.4.0 as stable in October 2026, but the app's BOM determines the actual resolved version. Before using any expressive-only API:
1. Inspect the BOM mapping / resolved dependency graph.
2. Check the API reference and experimental annotations.
3. Upgrade only as a separate, tested dependency change if the needed component is absent.
4. Avoid copying sample APIs from a newer release into this app without confirming availability.

## 10. Current implementation baseline and gaps

Latest visual commits recorded:
- `3052fb00b37f7010f50c5ae4c48d8a0ca9d70653` — expressive theme foundation.
- `9dca04605078911b4b37951582892671d68c5643` — expressive weather surfaces and inset floating navigation.

Already present:
- Light/dark color schemes with blue/teal weather accent.
- Opaque surfaces and a five-step rounded shape scale.
- Asymmetric hero surface and inset floating bottom navigation.

Still required:
- Retrieve the Figma design context, inspect its component variants, token names/values, typography, shapes and motion examples.
- Verify actual Material3 dependency/API availability.
- Replace default typography with deliberate Atmos typography roles after source inspection.
- Review each existing UI component against the inventory above.
- Improve adaptive phone/tablet navigation and layout.
- Implement meaningful motion and reduced-motion behavior.
- Add screenshot/Compose UI tests and accessibility checks.
- Validate visually on actual devices; no physical-device validation is implied by this document.

## 11. Implementation sequence

1. **Source extraction:** inspect Figma pages/components and official M3E docs; record exact tokens and variants with provenance.
2. **Theme completion:** finalize color, typography, shape, spacing and elevation tokens.
3. **Component foundation:** standardize buttons, cards, chips, app bars, navigation, progress and dialogs.
4. **Weather dashboard:** refine hero, location controls, metric containment, hourly/daily forecasts and AQI.
5. **Motion and adaptive behavior:** add state-driven transitions, reduced-motion support, phone/tablet layouts.
6. **Validation:** previews, tests, contrast/accessibility, performance profiling, CI and device testing.

## 12. Source references

- [Building with M3 Expressive](https://m3.material.io/blog/building-with-m3-expressive)
- [Material 3 Expressive design research](https://design.google/library/expressive-material-design-google-research)
- [Material 3 in Jetpack Compose](https://developer.android.com/develop/ui/compose/designsystems/material3)
- [Compose Material 3 release notes](https://developer.android.com/jetpack/androidx/releases/compose-material3)
- [Compose Material 3 API reference](https://developer.android.com/reference/kotlin/androidx/compose/material3/package-summary)

## 13. Non-negotiable project rules

- Work only in `tahsenahmmed/weather-app`, normally on `kotlin-migration`.
- Kotlin + Jetpack Compose is the target; Flutter remains read-only reference until audit/acceptance.
- Do not create a separate repository.
- Do not claim Figma token fidelity until the source has actually been inspected.
- Do not claim CI success, APK availability, feature parity or physical-device testing without evidence.
