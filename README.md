# Room Temp — Weather & Indoor Comfort

> **Accurate weather outside. Smart comfort inside.**

Room Temp is a Flutter weather app that does more than report the sky. Alongside
live conditions, hourly and 3‑day forecasts, and air quality, it **estimates the
temperature inside your room** from a physics‑based thermal model — factoring in
the outdoor weather, your room size, how much sun it gets, and whether an AC or
heater is running.

The whole UI dresses itself to the weather: the background scene, ink colors, and
card tints all change with the current condition and whether it's day or night at
the location you're viewing.

---

## Table of Contents

- [Features (A–Z)](#features-az)
- [Screens](#screens)
- [How the indoor estimate works](#how-the-indoor-estimate-works)
- [Tech stack](#tech-stack)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [Configuration](#configuration)
- [Testing](#testing)
- [Roadmap / known limitations](#roadmap--known-limitations)

---

## Features (A–Z)

### 🌦️ Weather

- **Live current conditions** — temperature, condition, "feels like", high/low for
  the day, sourced from [WeatherAPI.com](https://www.weatherapi.com/).
- **Hourly forecast** — a horizontally scrolling strip that rolls to start at the
  location's current hour and highlights the active hour.
- **3‑day forecast** — daily highs with condition icons, toggled from the same
  strip.
- **Air quality (AQI)** — GB‑DEFRA index with a plain‑language rating.
- **Rich weather details** — a card grid covering:
  - UV Index (with a WHO exposure bucket: Low → Extreme)
  - Sunrise / sunset, drawn as a live sun‑path arc
  - Wind speed **and direction** on a compass dial
  - Rainfall, "feels like", humidity, visibility (each with a derived caption)
  - Barometric pressure on a radial gauge

### 🏠 Indoor comfort (the signature feature)

- **Estimated indoor temperature** from a lumped‑capacitance (RC) thermal model.
- **Personalizable inputs** — room size (Small / Medium / Large), sunlight
  exposure (Direct Sun / Shaded / Night), and climate system (Air Conditioner /
  Heater / None).
- **Thermostat control** — a circular target‑temperature dial plus a "turned on
  at" time picker, so runtime is factored into the estimate.
- **Comfort read‑out** — the estimate is surfaced back on the home screen next to
  the outdoor temperature, and survives a failed weather refresh so your last
  number isn't lost.

### 📍 Location & cities

- **GPS home location** with **anchoring** — the home coordinate is snapped and
  held stable so it can't "drift" to a neighbouring place name as GPS jitters.
- **City search** — look up any city; input is validated and accent‑tolerant
  (e.g. "Washington, D.C.", "San Cristóbal").
- **Map picker** — an alternative to typing: pan a map to drop a pin and add that
  place, with Mapbox geocoding to search for an area.
- **Saved cities** — add, switch between, and swipe‑to‑delete (with undo)
  favourites; persisted across launches.
- **Instant home return** — a recent home snapshot shows immediately while a
  fresh copy loads quietly in the background; anything older than the cache
  window is re-fetched instead of being shown as current.
- **No location, no dead end** — declining location lets you pick a city by
  hand, and that choice is remembered as your location.

### 🎨 Experience & UI

- **Weather‑reactive scenes** — scene kinds (clear‑day, night, rain, snow, fog,
  smoke/haze, and a day/night cloudy variant) each with a full‑screen
  illustration and legibility‑matched text/card colors, chosen from the
  condition + day/night.
- **Switchable app icon** (Android) — pick from four launcher icons in Settings.
- **Day / night awareness** — uses the API's `is_day` for the *viewed* location,
  not just the device clock.
- **Animated splash** — full‑screen day or night scene with an animated wordmark.
- **First‑run onboarding** — a four‑slide feature tour.
- **Glassmorphism** — frosted, blurred cards and a draggable forecast sheet.
- **Edge‑to‑edge** — draws behind the status and navigation bars for a full‑bleed
  look.
- **°C / °F toggle** — switch units anytime; everything is stored in Celsius and
  converted only at display, and the choice is persisted.

### ♿ Robustness & quality

- **Overflow‑proof, responsive layouts** — every screen is verified to lay out
  without a single RenderFlex overflow across phone sizes from 300 px up to large
  phones, at accessibility text scales up to 1.5×.
- **Typed error handling** — network, server, API‑key, city‑not‑found, and four
  distinct location‑permission failures, each with a clear message and a suggested
  recovery action (retry / open app settings / open location settings).
- **Loading skeletons** — shimmer placeholders while data loads.
- **Crash‑hardened parsing** — defensive coercion of the weather payload and
  guards against NaN/Infinity in the thermal model.
- **Tested** — unit tests for the thermal model and scene mapping, widget tests,
  plus dedicated overflow‑guard suites for onboarding and the data screens.

---

## Screens

| Screen | What it does |
| --- | --- |
| **Splash** | Picks a day/night scene, warms the image cache, prefetches weather, then routes to onboarding (first run) or the room screen. |
| **Onboarding** | Four‑slide feature tour, shown once on first launch. |
| **Room Temperature** | Configure room size, sunlight, and climate system → calculates the indoor estimate. |
| **Home** | Weather‑scene background, outdoor (and indoor) temperature header, and a draggable sheet with the forecast + detail grid. |
| **City Search** | Search, save, open, and delete cities; unit toggle in the overflow menu. |

---

## How the indoor estimate works

The estimate is a three‑stage lumped‑capacitance model
(`lib/core/utils/room_thermal_model.dart`):

1. **Thermal lag** — the room only absorbs a fraction of the outdoor swing away
   from the day's mean (more for small rooms, less for large), so a shaded room
   stays below the hot afternoon peak.
2. **Solar / radiative offset** — added heat in direct sun (scaled by UV and
   reduced by wind), a small offset when shaded, and a cooling offset at night.
3. **HVAC** — an AC can only cool and a heater can only heat, each capacity‑limited
   and de‑rated by room size, approaching a steady state exponentially with a time
   constant that depends on runtime.

All temperatures are handled in Celsius internally and converted for display.

---

## Tech stack

- **Flutter** (Dart SDK `^3.11.5`), Material 3
- **[flutter_riverpod](https://pub.dev/packages/flutter_riverpod)** 3.x — state management
- **[http](https://pub.dev/packages/http)** — WeatherAPI.com client
- **[geolocator](https://pub.dev/packages/geolocator)** — GPS
- **[flutter_map](https://pub.dev/packages/flutter_map)** + **[latlong2](https://pub.dev/packages/latlong2)** — the map location picker
- **[shared_preferences](https://pub.dev/packages/shared_preferences)** — persistence (saved cities, unit, onboarding flag, home anchor)
- **[flutter_dotenv](https://pub.dev/packages/flutter_dotenv)** — API key loading (WeatherAPI + Mapbox geocoding)
- **[sleek_circular_slider](https://pub.dev/packages/sleek_circular_slider)** — thermostat dial
- **[share_plus](https://pub.dev/packages/share_plus)** / **[in_app_review](https://pub.dev/packages/in_app_review)** — share + rate actions
- **[flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons)** (dev) — app-icon generation
- **Inter** typeface — bundled locally as `assets/fonts/Inter.ttf` (no runtime font fetch)

---

## Architecture

A clean, layered structure with Riverpod view‑models between the UI and data:

- **`core/`** — framework‑agnostic building blocks: the thermal model, scene
  classification and theming, day/night and temperature utilities, location
  anchoring, theming tokens, a typed exception hierarchy, and constants.
- **`data/`** — models, the WeatherAPI repository/service, and Riverpod
  view‑models (weather, room‑temp estimate, saved cities, unit, derived scene).
- **`presentation/`** — screens and reusable widgets.

State highlights: a monotonic request token drops superseded fetches (so rapid
searches don't clobber each other), the home coordinate is anchored for stability,
and the resolved weather scene is memoized in a derived provider so it's computed
once per weather change rather than per frame.

## Project structure

```
lib/
├── core/
│   ├── constants/        # app strings
│   ├── error/            # typed AppException hierarchy
│   ├── theme/            # colors, typography, dimensions, ThemeData
│   └── utils/            # thermal model, scenes, day/night, location, temperature
├── data/
│   ├── models/           # WeatherModel + hourly/weekly
│   ├── repository/       # WeatherAPI payload → model mapping
│   ├── service/          # HTTP client
│   └── view_model/       # Riverpod notifiers (weather, room temp, cities, unit, scene)
├── presentation/
│   ├── screens/          # splash, onboarding, room temp, home, city search
│   └── widgets/          # cards, badges, glass container, graphics, nav, …
└── main.dart
test/                     # thermal model, scene mapping, widget & overflow guards
```

---

## Getting started

### Prerequisites

- Flutter SDK (Dart `^3.11.5`)
- A free **WeatherAPI.com** API key

### Setup

1. **Clone & install**

   ```bash
   git clone <repo-url>
   cd weather_app
   flutter pub get
   ```

2. **Add your API key.** Create a `.env` file in the project root:

   ```env
   WEATHER_API_KEY=your_weatherapi_com_key_here
   ```

3. **Run**

   ```bash
   flutter run
   ```

> **Location:** the app requests when‑in‑use location to resolve your home city.
> Android (`ACCESS_COARSE_LOCATION` / `INTERNET`) and iOS
> (`NSLocationWhenInUseUsageDescription`) permissions are already declared.

---

## Configuration

- **API key** — read from the bundled `.env` via `flutter_dotenv`. Keep `.env` out
  of version control. For production, prefer passing the key via
  `--dart-define` or fronting WeatherAPI with a small proxy so it isn't shipped in
  the app bundle.
- **Weather source** — `https://api.weatherapi.com/v1/forecast.json` with
  `days=3, aqi=yes`.
- **Assets** — scene illustrations live under `assets/home_screen/`,
  `assets/room_temperature/`, and `assets/onboarding/`; icons under `assets/icons/`.

---

## Testing

```bash
flutter analyze
flutter test
```

The suite covers:

- **Thermal model** — directional HVAC behaviour, thermal‑lag realism, robustness
  to missing/degenerate inputs, and label→enum mapping.
- **Scene mapping** — every condition/day‑night combination → the right scene.
- **Widgets** — the primary button.
- **Overflow guards** — onboarding across sizes × text scales, and the data‑dense
  screens (home in data/loading/error states, room, and search) across a matrix of
  phone **and tablet** sizes (portrait + landscape) and accessibility text scales.
- **Forecast sheet** — its resting height keeps the forecast strip and the Air
  Quality title on screen, and the reading below them off it, across that same
  matrix and every navigation‑bar inset.

---

## Releasing (Google Play)

### Versioning

`pubspec.yaml`'s `version: <name>+<code>` drives both Android values:
`versionName` (shown to users) and `versionCode` (Play's upload counter).

- **Bump `+<code>` for every upload**, including re‑uploads of the same build —
  Play rejects a version code it has already seen.
- Bump `<name>` when users should see a new version number.
- The in‑app version (Settings footer, About) reads `<name>` from the installed
  package, so it follows this file automatically.

```
version: 1.0.0+1   # first upload
version: 1.0.1+2   # next release
```

### Build

Release signing comes from `android/key.properties` (see
`android/key.properties.example`); without it the build uses debug keys, which
Play rejects.

```bash
flutter analyze
flutter test
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Upload `build/app/outputs/bundle/release/app-release.aab`. Keep the
`build/symbols` folder for that release: it is what turns an obfuscated Dart
stack trace back into readable code (`flutter symbolize`). The Android mapping
file is uploaded to Crashlytics by the Gradle plugin automatically.

### Crash reporting

Crashlytics only reports once `android/app/google-services.json` (from
`flutterfire configure`) is present; see `lib/core/error/crash_reporter.dart`.
Reporting is release‑only, and the privacy policy in
`assets/legal/privacy_policy.md` already describes it.

---

## Roadmap / known limitations

- The splash's day/night look comes from the device clock, so it can briefly
  differ from the location's actual day/night before the first fetch resolves.
- Sun‑position markers use the device clock, so a saved city in a very different
  timezone can be slightly off.
- The "now" highlight in the hourly strip is fixed when the data is fetched, so
  on a snapshot served from the cache it can point at the previous hour. Data is
  never shown for longer than the cache window (60 minutes), and returning to
  the app re‑fetches anything older.
- The icon set has five pieces of art, so clear and cloudy conditions share the
  nearest available glyph (a sun‑behind‑cloud with rain). New art is needed to
  fix this, not code.
- Declining location is supported (pick a city by hand), but with no location
  *and* no connection there is nothing to show — the screen waits for one or the
  other.

---

<p align="center"><em>Room Temp — Live. Local. Comfortable.</em></p>
