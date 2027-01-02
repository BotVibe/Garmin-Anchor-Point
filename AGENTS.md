# AGENTS.md

Guidance for coding agents working in this repository.

## Product

**Anchor Point** is a Garmin Connect IQ `watch-app` (Monkey C). The MVP is watch-only: continuous GPS, settable radius, and on-watch vibration/tone alarm when the boat leaves the circle. There is **no** FIT / activity recording.

- Connect IQ Store: https://apps.garmin.com/en-US/apps/db28a9a5-5c3f-4c0a-a5cd-fae895c40d0d
- GitHub: https://github.com/BotVibe/Garmin-Anchor-Point

## Documentation maintenance (required)

Keep **`README.md` and `AGENTS.md` automatically updated** whenever you change the project.

Update both files in the **same change** when any of the following moves:

- App name, UI copy, or user-facing terminology
- Controls, screens, or alarm behavior
- Build/sideload/simulator/test steps
- Unit test coverage or how tests are run
- Store listing, privacy text, or publish checklist (`store/`)
- Supported devices, permissions, or API assumptions
- Scope boundaries (what is in / out of MVP)

Do not defer doc updates. Prefer English for contributor-facing docs, comments, and commit messages. On-watch and Connect settings strings are localized (eng default + deu + fre). When store-facing claims change, update `store/listing-en.md` (master), `store/listing-de.md`, `store/listing-fr.md`, and `store/privacy-en.md` in the same change. Store screenshots/images remain English.

## Code map

| Path | Role |
|------|------|
| `source/AnchorPointApp.mc` | App lifecycle, GPS enable/disable, glance entry |
| `source/AnchorMonitor.mc` | UI, vibration/tone around session |
| `source/DisplayIdleController.mc` | Display full → dim @30s → off @40s; mute/alarm force full (backlight on state change only) |
| `source/AnchorSession.mc` | Pure state machine (setup/monitoring/alarm) — unit-tested |
| `source/Geo.mc` | Haversine distance, GPS quality gate (`QUALITY_GOOD` to start), outside-radius check |
| `source/UiColors.mc` | Colour vs 1-bit MIP palette (`(:colorDisplay)` / `(:monoDisplay)` jungle annotations) |
| `source/LayoutSafe.mc` | Subscreen-aware content band (`WatchUi.getSubscreen` + mono reserved-top fallback) + font-aware centred stacks (`lineCenterY` + `TEXT_JUSTIFY_VCENTER`) + round-chord footer fit |
| `source/RadiusPresets.mc` | Radius presets + snap/nudge helpers |
| `source/views/*` | Setup, Monitor, Alarm, Glance screens (LayoutSafe metrics) |
| `source/delegates/*` | Input handling and end-session menu |
| `source-test/*` | Run No Evil `(:test)` methods |
| `source-smoke/*` | UI-smoke entry (`SmokeAnchorPointApp`) — only via `smoke.jungle` |
| `resources/strings/strings.xml` | English (default) UI + settings strings |
| `resources-deu/strings/strings.xml` | German overrides |
| `resources-fre/strings/strings.xml` | French overrides |
| `resources-round-218x218/` (+ `-deu`/`-fre`) | Short MENU/menu copy for colour 218×218 |
| `resources-round-240x240/` (+ `-deu`/`-fre`) | Short MENU/menu copy for colour 240×240 |
| `resources/settings/*` | Default radius + alarm style settings (`@Strings.*` titles/list entries) |
| `manifest.xml` | App id, products, `Positioning`, languages `eng`/`deu`/`fre` |
| `monkey.jungle` | Release/store build; `base.excludeAnnotations = test;smoke` |
| `test.jungle` | Unit-test build; keeps `(:test)` + `(:smoke)` seeds for `-t` |
| `smoke.jungle` / `smoke-manifest.xml` | Deterministic UI harness (not for store) |
| `scripts/build.sh` | Normal/release PRG build (`-r`; no smoke symbols) |
| `scripts/build-smoke.sh` | UI-smoke PRG for simulator screenshots |
| `scripts/verify-release-builds.sh` | Build every manifest product; assert no smoke symbols |
| `scripts/test.sh` | String parity + manifest languages + layout budgets + unit-test build (`-t`) + `monkeydo -t` |
| `scripts/check-string-parity.sh` | Bidirectional string-id check eng↔deu↔fre |
| `scripts/check-manifest-languages.sh` | Fails if a `resources-<lang>` is missing from `manifest.xml` languages |
| `scripts/check-string-layout.py` | eng/deu/fre on-watch/settings width budgets (fenix7/venu3 + round 218/240 + Instinct 176) |
| `scripts/sim_ui_states.py` | Deterministic EN/DE/FR screenshots via smoke harness (fenix7 + venu3) |
| `scripts/sim_smoke.py` | Optional simulator smoke (force-locale bake + OCR menus) |
| `scripts/sim_locale_shots.py` | Trilingual screenshots via `~/.Garmin/ConnectIQ/simulator.ini` `Language=` (0≈eng, 6=fre, 7=deu) |
| `testdata/` | Sample GPX for simulator Activity Data drift tests |
| `store/` | Connect IQ Store listing (EN/DE/FR), privacy draft, asset/submit checklists |

## Testing

- Framework: Garmin **Run No Evil** (`Toybox.Test`), simulator only.
- `monkey.jungle` includes `source-test` but excludes `test` and `smoke` annotations for release; `test.jungle` keeps `(:smoke)` so unit tests can call session seed helpers under `-t`.
- Prefer testing pure logic in `Geo`, `RadiusPresets`, and `AnchorSession`. Keep UI/`Attention` side effects in `AnchorMonitor`.
- Deterministic UI screenshots (glance + setup / inside / outside / alarm / mute / menu × eng/deu/fre × fenix7/venu3): `python3 scripts/sim_ui_states.py`. Optional smoke phases `6`/`7` seed setup waiting-GPS and NeedGps refusal UI (also for Instinct 176×176). Set `SMOKE_EXTRA_SCREENS=setup-waiting-gps,setup-need-gps`, `SMOKE_ONLY_SCREENS=glance,mute` (targeted), and `SMOKE_NO_GLANCE=…` as needed. Each shot has a hard timeout (`SMOKE_SHOT_TIMEOUT`, default 180s) with up to `SMOKE_SHOT_RETRIES` (default 2) simulator kill/restart retries. German glance OCR accepts `öffnen` even when Tesseract drops the umlaut (`ffnen`); Instinct MIP glance OCR may stop at `Open a`. Smoke PRG omits `getGlanceView` / `:glance` so monkeydo opens each seeded full-app view directly; glance shots use the release PRG. Release must stay clean: `./scripts/verify-release-builds.sh`. `smoke-manifest.xml` lists screenshot targets including Instinct MIP, small colour rounds (218/240), fr965, and other large colour rounds (≥360: venu3/venu3s, epix2*, fenix8 43/47, fr265/fr955, venu2*, vivoactive5). `scripts/measure_content_offset.py` prefers each device's `simulator.json` LCD rect over blob detection when measuring vertical content offset.
- When changing geofence, radius, or alarm snooze/ack behavior, add/adjust tests in `source-test/` and update this section + README.
- When adding or renaming UI/settings strings, update `resources/`, `resources-deu/`, and `resources-fre/` together and keep `./scripts/check-string-parity.sh` and `python3 scripts/check-string-layout.py` green.
- `StringResourceTests.mc` asserts every UI/settings string resolves; re-run after switching simulator language when validating locales.
- Run: `./scripts/test.sh fenix7` or VS Code **Monkey C: Run Tests**.

## Conventions

- Product name: `Anchor Point` (unchanged across locales).
- Watch UI + Connect settings: English default (`resources/`), German (`resources-deu/`), French (`resources-fre/`); follow the watch language. No hard-coded user-facing text in Monkey C.
- Contributor docs, comments, and commit messages: **English**.
- Device-specific resources (if added later): `resources-<device|-family>-<lang>` so jungle qualifiers still resolve (language last).
- Radius presets: 15–50 m in 5 m steps, plus 75 / 100 m.
- Start monitoring only when GPS quality is `QUALITY_GOOD` (`Geo.isFixGood`); `QUALITY_USABLE` is not enough. A refused start shows `NeedGps` on the setup screen (plus the error tone).
- 1-bit MIP products in this manifest (`instinct2`, `instinct2s`, `instinct2x`, `instinct3solar45mm`) must use `UiColors` white/black so status/GPS/mute UI stays readable; colour devices keep green/yellow/orange/blue. Jungle `excludeAnnotations` picks `monoDisplay` vs `colorDisplay`.
- Instinct semi-octagon faces: lay out text with `LayoutSafe` below `WatchUi.getSubscreen()` (or a compact ~40% reserved-top fallback when the API returns null). Once content packs fully below the circle, use the full inset width (do not squeeze into a left column — that clips DE/FR on the left bezel). Compact Instinct screens drop the setup title + Keep-open / runtime / GPS-quality / alarm-body lines (keep short UP/DOWN + monitor radius) and pack from the top so labels fit without overlap or bottom clipping.
- Colour round ≤240px (`LayoutSafe.smallRound`): larger bottom pad; pack setup/monitor/alarm from the top; setup line step follows `Dc.getFontHeight` so FONT_SMALL title/radius do not overlap GPS; drop Keep-open + monitor GPS/runtime + alarm body/radius/UP-DOWN lines; short footer/menu copy in `resources-round-218x218` / `resources-round-240x240` (+ lang). Colour rounds ≥360px (`LayoutSafe.largeRound`, venu3 / fr965 / fenix 8, …) keep the full default wording, use a vertically balanced safe band (~10% top/bottom), centre line stacks with `TEXT_JUSTIFY_VCENTER` / `lineCentersFitted` (re-centre after chord-fitting Keep-open / MENU), and fit footers to the visible chord. fenix7-class 260–280px MIP uses the same centred `lineY` spacing. Mute and stop-confirm blocks are centred in the safe band on non-compact faces.
- Red outside/alarm/mute chrome uses white status/body text (`UiColors.onAlertBg` / `statusWarnOnAlert`) and white mute icon/ring (`muteAccentOnAlert`) so orange/grey on red stays readable on 64-colour MIP. Mute ring is icon-sized; paused/Distance sit below the arc and space by `Dc.getFontHeight` (AMOLED XTINY is taller than a fixed 16px step).
- `AppName` is always **Anchor Point** (manifest / store). Glance strip uses `GlanceTitle` (short “Anchor” on semioctagon faces; colour rounds fit the title to the visible chord at ~10% of screen height — glance Dc `titleY` is local, not screen Y — shift right when the default origin would clip the leading letter on faces such as fenix 8, and drop a trailing word before mid-word clipping on wide top-of-face strips such as venu3 / fr965; smaller rounds such as fr255s / fenix7s keep “Anchor Point” when it fits).
- Select hints: colour watches use `START:` except Instinct 3 AMOLED (`resources-instinct3amoled45mm`) which uses `GPS:` while keeping the colour layout. Semioctagon MIP overrides (`resources-semioctagon-176x176` / `163x156` + lang) use `GPS:` plus shorter AlarmBody/menu/keep-open/status/distance copy. Do not shorten the default colour-watch strings for ≥260px faces.
- Glance: `GlanceDetail` (“Tap to open”) only on touch screens; non-touch uses `GlanceOpen` (“Open app”). Draw `GlanceTitle` (not `AppName`) as the glance heading.
- Alarm style setting (`AlarmMode`): 0 = tone + vibrate (default), 1 = tone only, 2 = vibrate only.
- Alarm pulse plays `Attention.TONE_LOUD_BEEP` before vibrate (tone-first; avoid `TONE_ALARM`, which is often silent for CIQ apps). System Alert Tones must be On for sound outside a FIT activity.
- Acknowledge snoozes re-alarm for 60 s while still outside; mute UI shows yellow muted-speaker + CCW countdown ring; display stays full during mute/alarm.
- Stop menu labels: **Stop surveillance** / **Continue** (DE/FR similarly abbreviated). On round colour faces a centered `StopConfirmView` replaces Menu2 (which left-aligns into the round chord and clips Continue, including fenix7 260px); `resources-round-218x218` / `240x240` further shorten Stop/Continue. Mono / semi-octagon Instinct keeps Menu2.
- Monitoring display idle: full for 30 s, visual dim, then black/off at 40 s; first tap while off only wakes.
- No FIT / activity recording — end session simply stops monitoring.
- App must remain open while monitoring; do not promise background geofencing unless Connect IQ capabilities change and docs are updated.
- On glance-capable devices, provide `getGlanceView()` so the app appears in the glance list as well as the apps list; glance is preview/launch only (no background GPS).
- Glance process shares `onStart`/`onStop` with the full app: keep those entry points free of non-`(:glance)` types (construct `AnchorMonitor` / enable GPS only from `getInitialView`). Do not call `LayoutSafe` / `UiColors` / `AnchorMonitor` from `AnchorGlanceView` — annotate any glance-only helpers with `(:glance)` or keep the width/palette logic inline. Strings used by the glance view must set `scope="glance"` (or `background`) or `Rez` is unavailable at runtime.
- Glance drawing: never fill the glance Dc with opaque black — `clear()` with `COLOR_TRANSPARENT` so the system list chrome / selection highlight shows behind title, hint, and radius. Draw text with white foreground + transparent background (Instinct 1-bit stays readable on the black glance strip; colour devices match dark system glance text). Override `getGlanceTheme()` to `AppBase.GLANCE_THEME_BLUE` (`(:glance)`) so API 4.0+ lists use blue selection chrome; older products ignore the override.
- Phone companion / internet push are out of MVP unless explicitly requested — if added, update README + AGENTS.md immediately.

## Build notes

- Requires Connect IQ SDK and a downloaded device package (SDK Manager login).
- Developer key required to sign `.prg` / `.iq` builds.
- See README for VS Code, CLI build, test, and **Connect IQ Store publish** steps.
- Store upload and review require a human Garmin developer account; agents prepare `store/` materials and docs but cannot complete portal login/export without that environment.
