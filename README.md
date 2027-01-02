# Anchor Point (Garmin Connect IQ)

Watch-only MVP: set an anchor GPS point, monitor distance for a few hours, and alarm **on the watch** if the boat drifts beyond a chosen radius.

**Install:** [Connect IQ Store — Anchor Point](https://apps.garmin.com/en-US/apps/db28a9a5-5c3f-4c0a-a5cd-fae895c40d0d)  
**Source:** [github.com/BotVibe/Garmin-Anchor-Point](https://github.com/BotVibe/Garmin-Anchor-Point)

## Documentation maintenance

`README.md` and `AGENTS.md` must stay in sync with the project. Whenever behavior, naming, controls, build steps, tests, store listing, or scope changes, update both files (and `store/` listing docs when relevant) in the same change. Prefer doing this automatically as part of the work — do not leave docs for a later pass.

## Features

- Continuous GPS while the app session is open
- Launch from the **apps / activities list** or from the **glance list** (tap glance to open the full app)
- Set anchor at the current position when GPS quality is **good** (highest grade; “GPS OK” / usable is not enough)
- Radius presets: 15–50 m in 5 m steps, plus 75 / 100 m (default 50 m; also in Garmin Connect app settings)
- Monitor screen: distance, radius, GPS quality, runtime, inside/outside status
- Alarm: full-screen alert; style selectable in settings — tone + vibrate (default), tone only, or vibrate only (watch **Alert Tones** must be On, not only During Activity)
- Acknowledge silences the alarm for 60 s (display stays on with a yellow muted-speaker icon and countdown ring); radius can also be changed on the alarm screen
- While monitoring: display stays full for 30 s of idle, then dims, then goes black after 10 s more; tap or any control wakes it (mute/alarm keep full brightness)
- UI and Garmin Connect settings follow the watch language: English (default), German, French
- Run No Evil unit tests for geo, radius presets, and session state; string-id parity check across eng/deu/fre; manifest language check

## Important limits

- The app must stay open for the whole watch (2–3 h typical). Closing it stops monitoring.
- On watches with multitasking, leaving the app can pause GPS; keep Anchor Point in the foreground.
- No phone companion and no internet/Wi‑Fi remote alarm in this MVP.
- Battery use is similar to other outdoor GPS activities (GPS stays on while monitoring).

## Controls

| Screen | Action |
|--------|--------|
| Setup | **UP/DOWN** (or swipe): change radius |
| Setup | **START** (or **GPS** on Instinct): set anchor and start (needs **GPS good**; otherwise shows **Need good GPS**) |
| Monitor | **UP/DOWN**: change radius live |
| Monitor | **MENU** / **START** or **GPS** / **BACK**: stop menu (**Stop surveillance** / **Continue**) |
| Monitor | **Tap**: wake display if off / reset idle timeout |
| Alarm | **START** or **GPS** / tap / **BACK**: silence for 60 s (mute UI + ring; then re-alarms if still outside) |
| Alarm | **UP/DOWN**: change radius (clears alarm if you enlarge enough) |
| Alarm | **MENU**: stop menu (**Stop surveillance** / **Continue**) |

On 1-bit Instinct MIP watches, UI colours are forced to white/black for readability, layouts stay below `WatchUi.getSubscreen()` (with a reserved-top fallback when the API returns null) using the full width under the circle, and on-watch hints say **GPS:** (family string overrides). Compact Instinct screens drop the setup title + Keep-open / runtime / GPS-quality / alarm-body lines (keep UP/DOWN + monitor radius) and shorten status/distance labels so text fits. Colour watches keep green/blue accents on black and longer copy on ≥260px faces; **START:** hints except Instinct 3 AMOLED (**GPS:**). On smaller colour rounds (218 / 240px) the layout raises the bottom pad, drops Keep-open and a few secondary lines, shortens MENU/menu labels via `resources-round-*`, uses white text on red outside/alarm/mute screens, and sizes the mute countdown ring so it does not cross the paused/Distance labels (labels space by font height on large AMOLED faces too). Large colour rounds (≥360px, including venu3 / fr965) keep the full footer wording, centre the content block in a vertically balanced safe band (VCENTER line spacing), and fit Keep-open / MENU lines to the visible round chord so AMOLED text is not clipped at the edge. Round colour faces (including fenix7 260px) use a centered stop confirm instead of Menu2 so Continue is not clipped by the round chord. Non-touch glances show **Open app** instead of **Tap to open**; glance heading uses `GlanceTitle` (fitted to the visible round chord at the glance row, shifted right when the default origin would clip the leading letter on faces such as fenix 8; may drop to **Anchor** on wide top-of-face strips such as venu3 / fr965, and keeps **Anchor Point** on smaller rounds where it fits) while `AppName` stays **Anchor Point**. The glance canvas stays transparent (no opaque black fill) so the system selection highlight shows behind the text.

## Project layout

```
manifest.xml             # watch-app, products, Positioning
monkey.jungle            # release/store (excludes :test/:smoke; mono vs color palette)
source/
  AnchorPointApp.mc      # lifecycle + GPS + glance entry
  AnchorMonitor.mc       # UI / attention wrapper
  DisplayIdleController.mc # full → dim @30s → off @40s
  AnchorSession.mc       # pure monitoring state machine
  Geo.mc                 # haversine + radius breach helpers
  UiColors.mc            # colour vs 1-bit MIP palette (jungle annotations)
  RadiusPresets.mc       # 15–50 m (5 m steps), 75, 100 m
  views/                 # Setup, Monitor, Alarm, Glance
  delegates/             # input + stop menu
source-test/             # Run No Evil (:test) methods
source-smoke/            # UI-smoke app entry (smoke.jungle only; not in release)
resources/               # English default strings, icon, settings
resources-deu/           # German string overrides
resources-fre/           # French string overrides
test.jungle              # unit-test build (keeps :smoke seeds)
smoke.jungle             # deterministic UI harness (not for store)
scripts/build.sh         # normal/release PRG build
scripts/build-smoke.sh   # UI-smoke PRG for simulator screenshots
scripts/verify-release-builds.sh  # all manifest products; no smoke symbols
scripts/test.sh          # string parity + manifest languages + layout budgets + build with -t + monkeydo -t
scripts/check-string-parity.sh  # eng/deu/fre string-id check
scripts/check-manifest-languages.sh  # every resources-<lang> declared in manifest.xml
scripts/check-string-layout.py  # eng/deu/fre width budgets (fenix7/venu3/round 218·240/instinct 176)
scripts/sim_ui_states.py # deterministic EN/DE/FR UI screenshots via smoke harness
scripts/sim_smoke.py     # optional Connect IQ simulator smoke (locale bake + OCR)
scripts/sim_locale_shots.py  # trilingual screenshots via simulator.ini Language=
testdata/                # sample GPX for simulator Activity Data drift tests
store/                   # Connect IQ Store listing (EN/DE/FR), privacy, checklists
AGENTS.md                # guidance for coding agents
```

## Build (VS Code)

1. Install [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/), log in, download an SDK and at least one device (e.g. fenix7).
2. Install the **Monkey C** extension in VS Code and open this folder.
3. Generate a developer key (`Monkey C: Generate a Developer Key`) if you do not have one.
4. `Monkey C: Build Project` or run in the simulator (`Monkey C: Run App`).
5. Sideload the `.prg` via Garmin Express / Connect IQ App, or use the simulator GPS simulation to move outside the radius and verify the alarm.

## Build (CLI)

```bash
# After SDK + device packages are installed:
export CIQ_SDK_HOME="$(cat ~/.Garmin/ConnectIQ/current-sdk.cfg)"
export CIQ_PRIVATE_KEY=~/path/to/developer_key.pem
./scripts/build.sh fenix7
```

## Unit tests (Run No Evil)

Garmin’s **Run No Evil** framework (`Toybox.Test`) runs in the Connect IQ simulator. `(:test)` code is compiled only with `-t` / `--unit-test` and is stripped from normal device builds.

Coverage today:

- `GeoTests.mc` — distance, symmetry, fix quality, outside-radius boundary, GPS string ids
- `RadiusPresetsTests.mc` — preset list, snap-to-nearest, wrap-around nudge
- `AnchorSessionTests.mc` — arming rules, breach → alarm, acknowledge/rearm, stop, radius nudge, enlarging radius
- `StringResourceTests.mc` — every UI/settings `Rez.Strings.*` resolves non-empty in the active simulator language
- `scripts/check-string-parity.sh` — every string id in `resources/` exists in `resources-deu/` and `resources-fre/` (and vice versa); runs at the start of `test.sh`
- `scripts/check-manifest-languages.sh` — every `resources-<lang>` folder with strings is declared in `manifest.xml` `<iq:languages>` (and registered in `monkey.jungle`); otherwise monkeyc silently drops those strings. Runs from `test.sh`
- `scripts/check-string-layout.py` — conservative pixel-width budgets for on-watch and settings strings (eng/deu/fre × fenix7/venu3/instinct3solar45mm 176×176); runs from `test.sh`

```bash
# Build + run tests in the simulator (needs device package + GUI for simulator):
./scripts/test.sh fenix7

# Build test PRG only:
SKIP_SIMULATOR=1 ./scripts/test.sh fenix7

# String-id parity only:
./scripts/check-string-parity.sh
```

In VS Code: **Monkey C: Run Tests** (Test Explorer).

Manual UI checks (alarm screen / vibration) still need the simulator or a real watch.

### Deterministic UI screenshots (smoke harness)

`(:smoke)` seed helpers on `AnchorSession` / `AnchorMonitor` plus `source-smoke/` drive setup → inside → outside → alarm → mute → menu without flaky GPS UI automation. They are excluded from release via `monkey.jungle` `base.excludeAnnotations`. The smoke app omits `getGlanceView` so monkeydo opens each seeded full-app view directly (glance screenshots use the release PRG). Each shot has a hard timeout (`SMOKE_SHOT_TIMEOUT`, default 180s) with up to `SMOKE_SHOT_RETRIES` (default 2) simulator kill/restart retries. OCR reads the face crop and the window crop so Instinct MIP glance hints still match when Tesseract truncates `Open app`.

```bash
./scripts/build-smoke.sh fenix7
./scripts/build-smoke.sh venu3
python3 scripts/sim_ui_states.py   # fenix7+venu3 × eng/deu/fre → smoke-2.2.4/*.png
./scripts/verify-release-builds.sh # every manifest product; assert no smoke symbols
```

## Publish to the Connect IQ Store

**Live listing:** [Anchor Point on Connect IQ Store](https://apps.garmin.com/en-US/apps/db28a9a5-5c3f-4c0a-a5cd-fae895c40d0d)

Prepared materials live in [`store/`](store/) (listing copy, privacy draft, asset checklist). Agents and contributors must keep **README.md**, **AGENTS.md**, and `store/` listing docs updated together when publishing steps or product claims change.

### Already prepared in this repo

- Store listing text: [`store/listing-en.md`](store/listing-en.md) (master), [`store/listing-de.md`](store/listing-de.md), [`store/listing-fr.md`](store/listing-fr.md) — screenshots/images are English
- Privacy draft (on-device GPS only): [`store/privacy-en.md`](store/privacy-en.md)
- Screenshot checklist: [`store/assets/README.md`](store/assets/README.md)
- Pre-submit checklist: [`store/submission-checklist.md`](store/submission-checklist.md)
- App icon source: `resources/drawables/launcher_icon.svg`
- Device list / permissions / languages (`eng`, `deu`, `fre`): `manifest.xml`

### Update / resubmit steps (manual — Garmin developer account & local SDK)

1. **Keep listing copy in sync**  
   After product changes, update [`store/listing-en.md`](store/listing-en.md) and paste the long description / what’s-new into the developer portal so the live Store page matches the repo.

2. **Replace placeholders if still needed**  
   Put a real support/privacy email into `store/listing-en.md` and `store/privacy-en.md` (or host the privacy text on your site and link it).

3. **Final testing**  
   Run unit tests, then manually verify setup → monitoring → alarm → stop/continue → glance launch in the simulator and ideally on one real watch. Complete [`store/submission-checklist.md`](store/submission-checklist.md).

4. **Capture screenshots**  
   Follow [`store/assets/README.md`](store/assets/README.md) and save images under `store/assets/` (or upload directly from disk).

5. **Export `.iq`**  
   In VS Code: Command Palette → **Monkey C: Export Project** → choose an output folder.  
   This builds a signed `.iq` for all products in `manifest.xml` (needs SDK + device packages + developer key).

6. **Upload update**  
   Open the [Garmin Connect IQ developer site](https://developer.garmin.com/connect-iq/submit-an-app/), upload the new `.iq`, refresh listing text from `store/listing-en.md` (and DE/FR from `listing-de.md` / `listing-fr.md` when the portal supports those locales), screenshots (English UI), Free / no companion app / languages eng+deu+fre.

7. **Submit for review**  
   Garmin typically reviews within about **72 hours**. Fix any rejection notes and resubmit.

Official docs: [Publishing to the Store](https://developer.garmin.com/connect-iq/core-topics/publishing-to-the-store/), [App Review Guidelines](https://developer.garmin.com/connect-iq/app-review-guidelines/).

### Review notes specific to Anchor Point

- Describe the app honestly: **not** a life-saving navigation system; GPS accuracy varies; **app must stay open**.
- Permissions used: Positioning only (no Fit / Communications / developer cloud in MVP).
- Safety-oriented wording in the prepared listing is intentional — keep those caveats if you edit the text.
- Start requires **GPS good** (`QUALITY_GOOD`); glance is launch/preview only (no GPS in the glance process; strings used there need `scope="glance"`).

## Roadmap (out of scope)

- Android/iOS companion alarm over Bluetooth
- Internet push to a remote phone (via `makeWebRequest` / backend)
- Background monitoring without an open session
