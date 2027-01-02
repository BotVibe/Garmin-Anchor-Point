# Changelog

All notable changes to Anchor Point are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.2.4] - 2027-01-02

### Fixed
- Large colour round watches (Forerunner 965, Venu 3, and other ≥360px AMOLED faces): setup, monitor, alarm, mute, and stop-confirm content no longer sits several percent above the screen centre. `LayoutSafe` keeps the safe band vertically balanced, spaces lines with `TEXT_JUSTIFY_VCENTER`, and centres the mute / stop-confirm blocks; compact Instinct and small ≤240px colour packing (no-clipping) is unchanged.
- After chord-fitting Keep-open / MENU footers, the whole text stack is re-centred so the fitted footer does not leave an empty gap under the block (noticed on 360–416px large rounds).

### Changed
- Smoke screenshot manifest covers additional large colour rounds (≥360px) used for layout checks; `scripts/measure_content_offset.py` measures offsets against each device's `simulator.json` LCD rect (avoids false venu3 offsets from bezel/skin blob detection).

## [2.2.3] - 2027-01-01

### Fixed
- Small colour round watches (218px and 240px): setup, monitoring and alarm text no longer overlaps or gets cut off; shorter contextual labels keep footer hints inside the round screen in English, German and French.
- Stop confirmation: round colour watches, including fenix7, show a centred Stop / Continue screen instead of the clipped menu. Monochrome and semi-octagon Instinct watches keep the previous menu.
- Red alarm, outside-radius and muted-alarm screens: white text, mute icon and countdown ring improve contrast. The mute ring no longer crosses labels, and the muted-alarm and distance lines no longer overlap on Venu 3.
- Large colour round watches: footer hints and glance titles fit within the visible round screen; the Venu 3 glance title is no longer cut off mid-word.
- Glance background: transparent instead of opaque black, so the system selection highlight shows behind the glance text.

### Changed
- Glance list: blue glance theme on supported newer watches (Connect IQ API 4.0+); older watches keep their usual appearance.
- Layout checks now cover the 218px and 240px round colour screens and the Venu 3 glance title.
- Screenshot tooling supports the additional small colour watches, optional extra screens, and a timeout with simulator restart retries.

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
