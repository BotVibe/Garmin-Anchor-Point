#!/usr/bin/env python3
"""Fast EN centering screenshots — no OCR gate; fixed paint wait + optional soft OCR.

Uses the smoke harness like sim_ui_states.py but prioritises throughput for
quantitative layout measurement. Set CENTERING_LABEL to tag the artifact folder
(e.g. before-2.2.3 / before-2.2.2 / after).
"""
from __future__ import annotations

import os
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import sim_ui_states as smoke  # noqa: E402

LABEL = os.environ.get("CENTERING_LABEL", "shot")
ART = Path(os.environ.get("SMOKE_ARTIFACT_DIR", f"/opt/cursor/artifacts/centering/{LABEL}"))
DEVICES = [d.strip() for d in os.environ.get(
    "SMOKE_DEVICES", "fr965,venu3,fenix7,fr255s,instinct3solar45mm"
).split(",") if d.strip()]
LOCALES = [l.strip() for l in os.environ.get("SMOKE_LOCALES", "eng").split(",") if l.strip()]
SCREENS = [s.strip() for s in os.environ.get(
    "SMOKE_ONLY_SCREENS", "setup,monitor-inside,monitor-outside,mute,alarm,menu"
).split(",") if s.strip()]
PAINT_SEC = float(os.environ.get("CENTERING_PAINT_SEC", "8"))
MENU_PAINT_SEC = float(os.environ.get("CENTERING_MENU_PAINT_SEC", "10"))


def _window_ready() -> bool:
    """True when CIQ Simulator shows a loaded device (dark face pixels), not blank gray."""
    import numpy as np
    from PIL import Image

    try:
        x, y, w, h, wid = smoke.win_geom()
    except Exception:
        return False
    smoke.run(["xdotool", "windowactivate", "--sync", str(wid)], check=False)
    smoke.run(["xdotool", "windowraise", str(wid)], check=False)
    # Re-read after activate — device load resizes the window.
    try:
        x, y, w, h, wid = smoke.win_geom()
    except Exception:
        return False
    full = smoke.shot(f"_poll-{int(time.time()*1000)}.png")
    from PIL import Image as _Im

    crop = _Im.open(full).crop((x, y, x + w, y + h))
    try:
        full.unlink()
    except OSError:
        pass
    arr = np.asarray(crop.convert("RGB"))
    gray = arr.mean(axis=2)
    dark_frac = float((gray < 40).mean())
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    # Outside/alarm/mute use a red LCD fill — count that as a painted face too.
    red_frac = float(((r > 120) & (g < r * 0.55) & (b < r * 0.55) & ((r - g) > 40)).mean())
    # Blank pre-device chrome is uniform light gray (~215); loaded face is dark or red.
    return (dark_frac > 0.18 or red_frac > 0.12) and w >= 200 and h >= 200


def capture_one(device: str, loc: str, screen: str) -> Path:
    prefix = f"{device}-{loc}"
    dest_existing = ART / f"{prefix}-{screen}.png"
    if dest_existing.exists() and dest_existing.stat().st_size > 5000 and os.environ.get("CENTERING_RESUME", "1") == "1":
        print(f"  [skip] {dest_existing.name} already present", flush=True)
        return dest_existing
    smoke.write_phase(smoke.SCREEN_PHASE[screen])
    # Phase is compiled into SmokePhase.mc — rebuild for every screen.
    smoke.run([str(ROOT / "scripts/build-smoke.sh"), device], check=True)
    proc = None
    try:
        smoke.restart_sim()
        proc = __import__("subprocess").Popen(
            "sudo docker exec ciq-sim bash -lc "
            f"'export PATH=/sdk/bin:$PATH; timeout {smoke.SHOT_TIMEOUT_SEC} "
            f"monkeydo /app/bin/AnchorPoint-{device}-smoke.prg {device}'",
            shell=True,
            env=smoke.ENV,
        )
        # Wait until the device face paints (blank gray window is not usable).
        deadline = time.monotonic() + max(PAINT_SEC, MENU_PAINT_SEC) + 45
        painted = False
        while time.monotonic() < deadline:
            smoke.dismiss_audio_prompts()
            if _window_ready():
                painted = True
                break
            time.sleep(1.0)
        if not painted:
            print(f"  [WARN] {prefix} {screen}: paint timeout; capturing anyway", flush=True)
        else:
            # Extra settle after first paint (menus / fonts).
            time.sleep(2.0 if screen == "menu" else 1.0)
        smoke.dismiss_audio_prompts()
        dest, text = smoke.save_crop(prefix, screen)
        # Soft OCR log only — do not fail the capture.
        ok = smoke.matches(text, screen, loc) if screen in smoke.EXPECT else False
        print(
            f"  [{'OCR' if ok else 'shot'}] {prefix} {screen} -> {dest.name} "
            f"painted={painted} ocr={text[:100]!r}",
            flush=True,
        )
        return dest
    finally:
        smoke._terminate_proc(proc)
        smoke.kill_sim()


def main() -> int:
    smoke.ART = ART
    ART.mkdir(parents=True, exist_ok=True)
    print(f"Artifacts -> {ART}", flush=True)
    print(f"Devices={DEVICES} locales={LOCALES} screens={SCREENS}", flush=True)

    for d in DEVICES:
        smoke.run([str(ROOT / "scripts/build.sh"), d], check=True)

    for loc in LOCALES:
        smoke.set_language(smoke.LANG_CODE[loc])
        for d in DEVICES:
            print(f"\n===== {d} / {loc} =====", flush=True)
            for screen in SCREENS:
                try:
                    capture_one(d, loc, screen)
                except Exception as e:
                    print(f"  [FAIL] {d}-{loc} {screen}: {e}", flush=True)
    smoke.write_phase(0)
    print("done", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
