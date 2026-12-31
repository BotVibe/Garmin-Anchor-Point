# Changelog

All notable changes to Anchor Point are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed
- Small colour round watches (218px fr255s / vivoactive4s; 240px fenix7s / fenix6s / fr245 / fr945): raise `LayoutSafe` bottom pad, pack setup/monitor/alarm from the top on ≤240 colour faces (drop Keep-open + monitor GPS/runtime / alarm body+radius), space setup lines by font height so title / GPS / radius no longer overlap, and use `resources-round-218x218` / `resources-round-240x240` (+ deu/fre) short MENU / menu labels so footer hints clear the round chord
- Stop menu: on round colour faces use a centered `StopConfirmView` (Stop / Continue) instead of Menu2, which left-aligns into the round chord and clips Continue (including fenix7 260px); mono / semi-octagon Instinct keeps Menu2
- Red alarm / outside / mute screens: force white body/status text (`UiColors.onAlertBg` / `statusWarnOnAlert`) and white mute icon/ring (`muteAccentOnAlert`) so orange/grey on red stays readable on 64-colour MIP
- Mute countdown ring is icon-sized and labels sit below the arc (no text crossed by the ring); mute “Alarm paused” / Distance lines space by `Dc.getFontHeight` so AMOLED XTINY (venu3) no longer overlaps
- Large colour rounds (≥360px, e.g. venu3 / fr965 / fenix 8): raise the `LayoutSafe` bottom band and fit Keep-open / MENU footer lines to the visible chord so AMOLED XTINY hints are not clipped at the round edge; default ≥260px wording stays unchanged
- Glance title: fit against the visible round chord at the glance title row (~10% of screen height — glance `titleY` is Dc-local, not screen Y), shift the text right when the default origin would sit outside that chord (fenix 8 otherwise clips the leading “A” of “Anchor Point”), and prefer dropping a trailing word (“Anchor Point” → “Anchor”) over mid-word clipping on wide top-of-face strips (venu3 / fr965) while keeping the full title on smaller rounds where it fits (fr255s / fenix7s)
- Glance list: do not paint an opaque black glance background — clear with transparent so the system selection highlight shows through the title/hint/radius text (Forerunner 965-style AMOLED glance lists); text stays white with a transparent fill so prior radius/hint pixels are erased without covering chrome; `getGlanceTheme()` returns `GLANCE_THEME_BLUE` so the selection chrome uses the blue glance theme on API 4.0+ devices

### Changed
- `scripts/check-string-layout.py` budgets also cover round 218 / 240 colour family overrides (fr255s / fenix7s) and a venu3 glance first-word check
- `smoke-manifest.xml` lists small colour screenshot targets (fr255s / fenix7s / fr245 / fr945 / fenix6s / vivoactive4s, …) for the UI harness; `sim_ui_states.py` supports `SMOKE_EXTRA_SCREENS` / `SMOKE_NO_GLANCE`, a per-shot timeout with simulator restart retries, and German glance OCR that still matches `öffnen` when Tesseract drops the umlaut

## [2.2.2] - 2026-12-30

### Fixed
- Instinct Solar / other 1-bit MIP watches: GPS status, INSIDE/OUTSIDE, mute accents, and related coloured UI used `COLOR_GREEN` / `COLOR_ORANGE` / etc. that map to black on a black background — forced white (and black alarm background) via `UiColors` jungle annotations for `instinct2`, `instinct2s`, `instinct2x`, `instinct3solar45mm`
- Instinct semi-octagon layout: `LayoutSafe` reserves ~40% top (API or fallback) then uses full width under the circle; compact screens pack from the top, drop setup title + Keep-open / runtime / GPS-quality / alarm-body (keep short UP/DOWN + monitor radius), and shorten status/distance labels; glance uses `GlanceTitle` “Anchor” / “Open app” on non-touch while `AppName` stays **Anchor Point** for the manifest
- Refusing start when GPS is not `QUALITY_GOOD` now shows the on-screen `NeedGps` message (still plays the error tone); requirement itself unchanged
- Instinct MIP on-watch hints use `GPS:` (actual button label); Instinct 3 AMOLED also uses `GPS:` (colour layout unchanged); other colour watches keep `START:`; short MIP-only copy lives in `resources-semioctagon-*` family overrides
- Non-touch glances show `GlanceOpen` (“Open app”) instead of “Tap to open”
- Store listing EN/DE/FR: START vs GPS (Instinct) wording

### Changed
- Glance detail lines use white (not light gray) so 1-bit glances stay readable
- `scripts/check-string-layout.py` budgets colour devices on default strings and Instinct 176×176 on family overrides
- New `LayoutSafe.mc` shared metrics for subscreen-aware screens

## [2.2.1] - 2026-10-26

### Fixed
- Glance IQ! crash: do not construct `AnchorMonitor` / enable GPS in `onStart`/`onStop` (glance and full app share those entry points; non-`(:glance)` types are unavailable in the glance process)
- Glance IQ! crash: mark glance UI strings (`AppName`, `GlanceDetail`, `MetersUnit`) with `scope="glance"` so `Rez` resolves in the glance process
- Glance layout: small left inset so title/detail are less likely to clip against round-display chrome
- Glance layout: two-line hint + radius so the venu3 glance strip does not clip “radius 50 m”
- Shorten German/French glance hints and stop-menu labels so they fit round 260px displays (fenix7 family)
- Shorten English/French alarm body copy so it fits fenix7 tiny-font width
- Shorten stop-menu cancel labels (Continue / Continuer) so Menu2 rows are not clipped on round 260px bezels

### Added
- `scripts/check-string-layout.py` layout budget check for eng/deu/fre (run from `test.sh`)
- `scripts/sim_smoke.py` Connect IQ simulator smoke driver (locale bake + OCR menus)
- `scripts/sim_locale_shots.py` trilingual screenshot helper (simulator.ini `Language=` + OCR)
- `scripts/sim_ui_states.py` + `smoke.jungle` / `source-smoke/`: deterministic UI screenshots (setup/monitor/alarm/mute/menu) via `(:smoke)` session seeds (stripped from release via `base.excludeAnnotations`)
- `scripts/build-smoke.sh`, `scripts/verify-release-builds.sh`, `test.jungle` (unit tests keep `:smoke` seeds)
- `StringResourceTests.mc`: assert every UI/settings string resolves in the active simulator language
- `testdata/anchor-drift.gpx` sample track for simulator Activity Data drift tests

## [2.2.0] - 2026-10-25

### Added
- German (`resources-deu`) and French (`resources-fre`) UI and Garmin Connect settings strings; the watch language selects the locale (English default in `resources/`)
- Connect IQ Store listing in German and French: `store/listing-de.md`, `store/listing-fr.md` (English remains the master listing; store images show the English UI)
- `scripts/check-string-parity.sh`: bidirectional string-id check across eng/deu/fre (run from `test.sh`)
- `scripts/check-manifest-languages.sh`: fails if a `resources-<lang>` folder is not declared in `manifest.xml` / `monkey.jungle` (run from `test.sh`)

### Changed
- Manifest languages: `eng`, `deu`, `fre`; `monkey.jungle` registers language resource paths
- Hard-coded mute countdown `s` suffix replaced with `SecondsUnit` string resource

## [2.1.2] - 2026-09-17

### Fixed
- Alarm tone: play `TONE_LOUD_BEEP` before vibrate (was `TONE_ALARM` after vibrate, which is often silent for Connect IQ apps)
- Compile: expose mute duration via `getAlarmMuteTotalSeconds()` (Monkey C cannot read class `const` as `AnchorSession.ALARM_SNOOZE_SECONDS`)

### Changed
- Rewrote Connect IQ Store listing: shorter copy and clearer, sequential how-to steps
- Refreshed store screenshots to match current on-watch UI strings and layout

## [2.1.1] - 2026-09-14

### Fixed
- Mute screen overlap: fixed-column layout (status → ring/icon → distance → pause countdown → radius) so text no longer stacks on top of itself on round displays
- IQ! crash hardening: `Attention.backlight` only on on/off state changes (no per-second refresh during mute/force-full; alarm pulse no longer re-asserts backlight)

### Changed
- Removed `ViewLayout` helper; setup/alarm/monitor hints use fixed Y positions
- Dim uses darker text colors only (no dense overlay line loop); unused muted-speaker bitmap removed

## [2.1.0] - 2026-09-14

### Added
- Mute UI: yellow muted-speaker icon and countdown ring (depletes counterclockwise from 12 o'clock) while the alarm is silenced
- Monitoring display idle: full brightness for 30 s, then dim, then black after 10 s more; wake on tap/controls (mute and active alarm keep full brightness)
- Glance entry: app appears in the watch glance list; tap opens the full watch-app (monitoring still requires the app to stay open)
- Fresh Connect IQ Store screenshots and promo banner for 2.1.0

### Changed
- Shortened on-watch hint labels (setup/alarm/monitor) and raised them so round displays (e.g. Forerunner 965) show the full text
- Monitoring can start only when GPS quality is `QUALITY_GOOD` (not merely `QUALITY_USABLE`)
- Stop menu wording: Stop surveillance / Continue surveillance
- Store listing and README cross-link the GitHub repo and the Connect IQ Store page
- Docs pass: README/AGENTS/store listing aligned with current product behavior

## [2.0.0] - 2026-09-11

### Added
- Radius presets in 5 m steps from 15–50 m (plus 75 / 100 m)
- Alarm style setting: tone + vibrate, tone only, or vibrate only
- 60 s alarm snooze after acknowledge so radius can be adjusted or the session ended while still outside
- Alarm screen controls: UP/DOWN change radius; MENU ends the session; enlarging enough to be inside clears the alarm

### Changed
- End-session menu is End / Cancel only (no Save / Discard)
- Store listing, privacy text, README, and AGENTS.md updated for the new behavior

### Removed
- FIT / activity recording and the Fit permission (monitoring is GPS-only)

### Fixed
- Unusable short window to silence the alarm and change radius while drifting outside

## [1.0.0] - 2026-09-10

### Added
- Initial public Connect IQ Store release (Anchor Point watch app)
- GPS anchor monitoring with adjustable radius and on-watch alarm
- Store listing materials, screenshots, and release package under `release/connectiq/`
