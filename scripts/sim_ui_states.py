#!/usr/bin/env python3
"""Deterministic UI-state screenshots via the smoke harness PRG.

Smoke PRG omits getGlanceView so monkeydo opens the seeded full-app view
directly (no glance double-click). Glance screenshots use the release PRG.
Each capture uses a fresh simulator container.
"""
from __future__ import annotations

import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ART = Path(os.environ.get("SMOKE_ARTIFACT_DIR", "/opt/cursor/artifacts/screenshots/smoke-2.2.3"))
SDK = Path(
    os.environ.get("CIQ_SDK_HOME")
    or Path.home().joinpath(".Garmin/ConnectIQ/current-sdk.cfg").read_text().strip()
)
INI = Path.home() / ".Garmin/ConnectIQ/simulator.ini"
PHASE_FILE = ROOT / "source-smoke" / "SmokePhase.mc"
DISPLAY = os.environ.get("DISPLAY", ":1")
ENV = {**os.environ, "DISPLAY": DISPLAY, "PATH": f"{SDK}/bin:{os.environ.get('PATH', '')}"}

LANG_CODE = {"eng": 0, "deu": 7, "fre": 6}

SCREENS = [
    "setup",
    "monitor-inside",
    "monitor-outside",
    "alarm",
    "mute",
    "menu",
]
# Optional extra setup states (smoke phases 6/7) — include via SMOKE_EXTRA_SCREENS.
EXTRA_SCREENS = {
    "setup-waiting-gps": 6,
    "setup-need-gps": 7,
}
SCREEN_PHASE = {name: i for i, name in enumerate(SCREENS)}
SCREEN_PHASE.update(EXTRA_SCREENS)

EXPECT = {
    "glance": {
        # Touch: Tap/Toucher; button-only Instinct: Open app / Ouvrir.
        # Require both title-ish + open hint so full-app setup shots cannot pass.
        # Instinct MIP glance text is small; Tesseract may stop at "Open a".
        "eng": [[r"Tap to open|Open app|Open a", r"Anchor|50\s*m"]],
        # Tesseract often drops the umlaut in "öffnen" ("dffnen" / "éffnen").
        "deu": [[r"Tipp|öffnen|offnen|ffnen", r"Anchor|50\s*m"]],
        "fre": [[r"Toucher|Ouvrir|Ouvri", r"Anchor|50\s*m"]],
    },
    "setup": {
        # Colour watches show Keep-open; Instinct compact drops title + Keep-open.
        "eng": [[r"START:|GPS:"], [r"UP/DOWN"], [r"GPS good|Need good|Radius|set"]],
        "deu": [[r"START:|GPS:"], [r"UP/DOWN"], [r"GPS gut|nötig|Radius|setzen"]],
        "fre": [[r"START:|GPS:"], [r"UP/DOWN"], [r"GPS bon|requis|Rayon|démarrer|fixer"]],
    },
    "monitor-inside": {
        # Prefer status word; fall back to seeded distance (colored OCR is flaky).
        "eng": [[r"INSIDE"], [r"(Dist|Distance):\s*11"], [r"Radius:\s*50"]],
        "deu": [[r"DRIN|INNERHALB"], [r"(Dist|Distanz|Distance):\s*11"], [r"Radius:\s*50"]],
        "fre": [[r"DEDANS"], [r"(Dist|Distance):\s*11"], [r"Rayon:\s*50"]],
    },
    "monitor-outside": {
        "eng": [[r"OUTSIDE"], [r"(Dist|Distance):\s*189"], [r"Radius:\s*50"]],
        "deu": [[r"RAUS|AUSSERHALB|AUßERHALB|AUSSER"], [r"(Dist|Distanz|Distance):\s*189"], [r"Radius:\s*50"]],
        "fre": [[r"DEHORS"], [r"(Dist|Distance):\s*189"], [r"Rayon:\s*50"]],
    },
    "alarm": {
        # Dense ≤240 colour drops AlarmBody — match ack/menu/distance instead.
        "eng": [[r"\bALARM\b"], [r"Outside|silence|START:|GPS:|Distance|MENU"]],
        "deu": [[r"\bALARM\b"], [r"Außerhalb|Ausserhalb|Ankerkreis|stumm|START:|GPS:|Dist|MENÜ"]],
        "fre": [[r"ALARME"], [r"Hors zone|ancrage|silence|60\s*s|START:|GPS:|Distance|MENU"]],
    },
    "mute": {
        # Full: "Alarm paused"; round-218 short: "Paused" / "Pausiert" / "En pause".
        "eng": [[r"Alarm paused|paused\s*\d|Paused\s*\d"], [r"Distance:\s*189\s*m", r"paused|Paused|OUTSIDE"]],
        "deu": [[r"pausiert|Pausiert"], [r"(Dist|Distanz|Distance):\s*189", r"pausiert|Pausiert|RAUS|AUSSER"]],
        "fre": [[r"Alarme en pause|en pause|En pause"], [r"Distance:\s*189", r"pause|DEHORS"]],
    },
    "menu": {
        # Round colour: StopConfirmView ("Stop surveillance" / short "Stop"); Instinct Menu2.
        "eng": [[r"Stop surveillance|^\s*Stop\b|Continue"]],
        "deu": [[r"beenden|Beenden|Überwachung|Uberwachung|Uberw|Fortsetzen"]],
        "fre": [[r"Arrêter|Arreter|surveillance|Continuer"]],
    },
    "setup-waiting-gps": {
        "eng": [[r"START:|GPS:"], [r"Acquiring|Radius|UP/DOWN"]],
        "deu": [[r"START:|GPS:"], [r"empfangen|Radius|UP/DOWN"]],
        "fre": [[r"START:|GPS:"], [r"Acquisition|Rayon|UP/DOWN"]],
    },
    "setup-need-gps": {
        "eng": [[r"Need good GPS|GPS OK|START:|GPS:"]],
        "deu": [[r"nötig|GPS OK|START:|GPS:"]],
        "fre": [[r"requis|GPS OK|START:|GPS:"]],
    },
}


def run(cmd, check=False, timeout=None, **kw):
    return subprocess.run(cmd, check=check, timeout=timeout, env=ENV, **kw)


def sh(cmd: str) -> str:
    p = run(cmd, shell=True, text=True, capture_output=True)
    return (p.stdout or "") + (p.stderr or "")


def win_geom():
    out = sh("xdotool search --name 'CIQ Simulator'")
    wids = [l.strip() for l in out.splitlines() if l.strip().isdigit()]
    if not wids:
        raise RuntimeError("CIQ Simulator not found")
    wid = wids[-1]
    g = sh(f"xdotool getwindowgeometry --shell {wid}")
    vals = dict(line.split("=", 1) for line in g.splitlines() if "=" in line)
    return int(vals["X"]), int(vals["Y"]), int(vals["WIDTH"]), int(vals["HEIGHT"]), wid


def shot(name: str) -> Path:
    """Capture desktop to ART/name. Unlink first — scrot never overwrites."""
    ART.mkdir(parents=True, exist_ok=True)
    path = ART / name
    stem = path.stem
    for attempt in range(4):
        if path.exists():
            path.unlink()
        for stale in ART.glob(f"{stem}_*.png"):
            try:
                stale.unlink()
            except OSError:
                pass
        run(["scrot", str(path)], check=False)
        if path.exists() and path.stat().st_size > 1000:
            return path
        # scrot sometimes writes stem_NNN.png instead; adopt newest sidecar.
        sides = sorted(ART.glob(f"{stem}_*.png"), key=lambda p: p.stat().st_mtime, reverse=True)
        if sides:
            sides[0].replace(path)
            if path.exists() and path.stat().st_size > 1000:
                return path
        time.sleep(0.4)
    raise RuntimeError(f"scrot did not write {path}")


def crop_win(src: Path, dest: Path, x, y, w, h):
    from PIL import Image

    Image.open(src).crop((x, y, x + w, y + h)).save(dest)


def ocr_preprocess(path: Path) -> Path:
    """Grayscale tuned for CIQ UI: white/green/yellow on black or red.

    Max-RGB washes yellow into red backgrounds; use max(G,B) plus luminance
    so status / mute countdown text stays readable for tesseract.
    Intermediate files go under /tmp (not the artifact dir).
    """
    from PIL import Image
    import numpy as np

    im = Image.open(path).convert("RGB")
    arr = np.asarray(im, dtype=np.uint16)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    # Yellow/green/cyan/white on red or black.
    chroma = np.maximum(g, b)
    white = np.minimum(np.minimum(r, g), b)
    bright = np.maximum(chroma, white).astype(np.uint8)
    out = Image.fromarray(bright, mode="L")
    out = out.point(lambda v: 0 if v < 50 else (255 if v > 160 else int((v - 50) * 255 / 110)))
    prep = Path("/tmp") / f"smoke-ocr-{path.stem}.png"
    out.save(prep)
    return prep


def ocr(path: Path) -> str:
    prep = ocr_preprocess(path)
    texts = []
    for img in (prep, path):
        for psm in ("6", "11"):
            p = run(
                ["tesseract", str(img), "stdout", "--psm", psm],
                capture_output=True,
                text=True,
            )
            texts.append(p.stdout or "")
    return "\n".join(texts)


def matches(text: str, screen: str, loc: str) -> bool:
    for group in EXPECT[screen][loc]:
        if all(re.search(p, text, re.I) for p in group):
            return True
    return False


def set_language(code: int):
    try:
        text = INI.read_text() if INI.exists() else ""
    except PermissionError:
        text = sh(f"sudo cat {INI}")
    if re.search(r"^Language=", text, re.M):
        text = re.sub(r"^Language=.*$", f"Language={code}", text, flags=re.M)
    else:
        text += f"\nLanguage={code}\n"
    tmp = Path("/tmp/simulator.ini.smoke")
    tmp.write_text(text)
    run(["sudo", "cp", str(tmp), str(INI)], check=True)
    run(["sudo", "chmod", "666", str(INI)], check=False)


def write_phase(phase: int):
    PHASE_FILE.write_text(
        "import Toybox.Lang;\n\n"
        "//! Overwritten by scripts/sim_ui_states.py before each single-screen capture.\n"
        "//! 0=setup 1=inside 2=outside 3=alarm 4=mute 5=menu\n"
        "//! 6=setup-waiting-gps 7=setup-need-gps (refusal message)\n"
        "module SmokePhase {\n"
        f"    const PHASE as Number = {phase};\n"
        "}\n"
    )


def dismiss_audio_prompts():
    out = sh("xdotool search --name 'Activity Audio Prompts'")
    for wid in out.split():
        if wid.isdigit():
            run(["xdotool", "windowkill", wid], check=False)


# Hard ceiling per screenshot attempt (paint + OCR loops). On timeout the
# simulator is killed/restarted and the shot is retried (see capture_*).
SHOT_TIMEOUT_SEC = int(os.environ.get("SMOKE_SHOT_TIMEOUT", "180"))
SHOT_RETRIES = int(os.environ.get("SMOKE_SHOT_RETRIES", "2"))


def kill_sim():
    run("sudo docker rm -f ciq-sim >/dev/null 2>&1", shell=True)
    time.sleep(0.3)
    for name in ("CIQ Simulator", "Activity Audio Prompts"):
        for wid in sh(f"xdotool search --name '{name}'").split():
            if wid.isdigit():
                run(["xdotool", "windowkill", wid], check=False)


def restart_sim():
    kill_sim()
    time.sleep(0.5)
    run("xhost +local:root >/dev/null 2>&1", shell=True)
    sdk = str(SDK)
    cmd = (
        "sudo docker run -d --name ciq-sim --network host "
        f"-e DISPLAY={DISPLAY} -e QT_X11_NO_MITSHM=1 "
        "-v /tmp/.X11-unix:/tmp/.X11-unix "
        "-v /home/ubuntu/.Xauthority:/root/.Xauthority:ro "
        "-v /workspace:/app "
        "-v /home/ubuntu/garmin/developer_key.der:/key.der:ro "
        "-v /home/ubuntu/.Garmin/ConnectIQ:/root/.Garmin/ConnectIQ "
        f"-v {sdk}:/sdk:ro "
        "-w /app --entrypoint bash "
        "ghcr.io/matco/connectiq-tester:latest "
        "-lc 'export PATH=/sdk/bin:$PATH; /sdk/bin/simulator >/tmp/sim.log 2>&1; sleep infinity'"
    )
    run(cmd, shell=True, check=True)
    time.sleep(8)


def face_crop(win_crop: Path) -> Path:
    """Tighter square around the round face — better OCR, less bezel chrome."""
    from PIL import Image

    im = Image.open(win_crop)
    w, h = im.size
    side = min(w, h) * 55 // 100
    cx, cy = w // 2, h * 48 // 100
    box = (cx - side // 2, cy - side // 2, cx + side // 2, cy + side // 2)
    out = Path("/tmp") / f"smoke-face-{win_crop.stem}.png"
    im.crop(box).save(out)
    return out


def save_crop(prefix: str, screen: str) -> tuple[Path, str]:
    dismiss_audio_prompts()
    x, y, w, h, _ = win_geom()
    # Canonical artifact: device-lang-screen.png (window crop, not full desktop).
    dest = ART / f"{prefix}-{screen}.png"
    if dest.exists():
        dest.unlink()
    full = shot(f"_full-{prefix}-{screen}.png")
    crop_win(full, dest, x, y, w, h)
    try:
        full.unlink()
    except OSError:
        pass
    # OCR the face first (less bezel chrome). Also OCR the window crop:
    # Instinct MIP glance hints ("Open app") sit left of the face crop and
    # Tesseract often misses them on the tight square alone.
    face = face_crop(dest)
    return dest, ocr(face) + "\n" + ocr(dest)


def _terminate_proc(proc: subprocess.Popen | None) -> None:
    if proc is None:
        return
    try:
        proc.terminate()
        proc.wait(timeout=3)
    except Exception:
        try:
            proc.kill()
        except Exception:
            pass


def capture_glance(device: str, loc: str) -> bool:
    """Release PRG shows glance on load (has getGlanceView)."""
    prefix = f"{device}-{loc}"
    release = ROOT / "bin" / f"AnchorPoint-{device}.prg"
    if not release.exists():
        run([str(ROOT / "scripts/build.sh"), device], check=True)
    last = ""
    ok = False
    attempts = 1 + max(0, SHOT_RETRIES)
    for attempt in range(1, attempts + 1):
        proc = None
        started = time.monotonic()
        try:
            restart_sim()
            proc = subprocess.Popen(
                "sudo docker exec ciq-sim bash -lc "
                f"'export PATH=/sdk/bin:$PATH; timeout {SHOT_TIMEOUT_SEC} "
                f"monkeydo /app/bin/AnchorPoint-{device}.prg {device}'",
                shell=True,
                env=ENV,
            )
            time.sleep(8)
            while time.monotonic() - started < SHOT_TIMEOUT_SEC:
                dismiss_audio_prompts()
                _, last = save_crop(prefix, "glance")
                if matches(last, "glance", loc):
                    ok = True
                    break
                time.sleep(0.6)
            if ok:
                break
            print(
                f"  [RETRY] {prefix} glance attempt {attempt}/{attempts} "
                f"timed out or OCR miss after {SHOT_TIMEOUT_SEC}s",
                flush=True,
            )
        except Exception as e:
            print(f"  [RETRY] {prefix} glance attempt {attempt}/{attempts}: {e}", flush=True)
        finally:
            _terminate_proc(proc)
            # Always tear down — docker monkeydo can outlive the host Popen.
            kill_sim()
    print(f"  [{'PASS' if ok else 'FAIL'}] {prefix} glance: {last[:160]!r}", flush=True)
    return ok


def capture_one(device: str, loc: str, screen: str) -> bool:
    """Smoke PRG opens seeded view directly (no glance)."""
    prefix = f"{device}-{loc}"
    write_phase(SCREEN_PHASE[screen])
    run([str(ROOT / "scripts/build-smoke.sh"), device], check=True)
    last = ""
    ok = False
    attempts = 1 + max(0, SHOT_RETRIES)
    for attempt in range(1, attempts + 1):
        proc = None
        started = time.monotonic()
        try:
            restart_sim()
            proc = subprocess.Popen(
                "sudo docker exec ciq-sim bash -lc "
                f"'export PATH=/sdk/bin:$PATH; timeout {SHOT_TIMEOUT_SEC} "
                f"monkeydo /app/bin/AnchorPoint-{device}-smoke.prg {device}'",
                shell=True,
                env=ENV,
            )
            # Direct full-app load; allow a few seconds for first paint / menu push.
            time.sleep(7 if screen != "menu" else 9)
            while time.monotonic() - started < SHOT_TIMEOUT_SEC:
                dismiss_audio_prompts()
                _, last = save_crop(prefix, screen)
                if matches(last, screen, loc):
                    ok = True
                    break
                time.sleep(1.0)
            if ok:
                break
            print(
                f"  [RETRY] {prefix} {screen} attempt {attempt}/{attempts} "
                f"timed out or OCR miss after {SHOT_TIMEOUT_SEC}s",
                flush=True,
            )
        except Exception as e:
            print(f"  [RETRY] {prefix} {screen} attempt {attempt}/{attempts}: {e}", flush=True)
        finally:
            _terminate_proc(proc)
            # Always tear down — docker monkeydo can outlive the host Popen.
            kill_sim()
    print(f"  [{'PASS' if ok else 'FAIL'}] {prefix} {screen}: {last[:160]!r}", flush=True)
    return ok


def capture_pair(device: str, loc: str) -> dict[str, bool]:
    set_language(LANG_CODE[loc])
    res = {"glance": capture_glance(device, loc)}
    for screen in SCREENS:
        try:
            res[screen] = capture_one(device, loc, screen)
        except Exception as e:
            print(f"  [FAIL] {device}-{loc} {screen}: ERROR {e}", flush=True)
            res[screen] = False
    write_phase(0)
    return res


def active_screens() -> list[str]:
    # SMOKE_ONLY_SCREENS=glance,mute — targeted confirm without the full matrix.
    only = [s.strip() for s in os.environ.get("SMOKE_ONLY_SCREENS", "").split(",") if s.strip()]
    if only:
        out = []
        for s in only:
            if s == "glance":
                continue
            if s in SCREEN_PHASE and s not in out:
                out.append(s)
        return out
    extra = [s.strip() for s in os.environ.get("SMOKE_EXTRA_SCREENS", "").split(",") if s.strip()]
    out = list(SCREENS)
    for s in extra:
        if s in EXTRA_SCREENS and s not in out:
            out.append(s)
    return out


def want_glance() -> bool:
    only = [s.strip() for s in os.environ.get("SMOKE_ONLY_SCREENS", "").split(",") if s.strip()]
    if only:
        return "glance" in only
    return True


def main() -> int:
    devices = [d.strip() for d in os.environ.get("SMOKE_DEVICES", "fenix7,venu3").split(",") if d.strip()]
    locales = [l.strip() for l in os.environ.get("SMOKE_LOCALES", "eng,deu,fre").split(",") if l.strip()]
    no_glance = {d.strip() for d in os.environ.get("SMOKE_NO_GLANCE", "").split(",") if d.strip()}
    screens = active_screens()
    do_glance = want_glance()
    ART.mkdir(parents=True, exist_ok=True)

    for d in devices:
        run([str(ROOT / "scripts/build.sh"), d], check=True)

    summary = {}
    for loc in locales:
        for d in devices:
            print(f"\n===== {d} / {loc} =====", flush=True)
            try:
                set_language(LANG_CODE[loc])
                res = {}
                if not do_glance or d in no_glance:
                    if d in no_glance and do_glance:
                        print(f"  [SKIP] {d}-{loc} glance (device has no CIQ glance)", flush=True)
                    res["glance"] = True  # N/A counts as ok for summary
                else:
                    res["glance"] = capture_glance(d, loc)
                for screen in screens:
                    try:
                        res[screen] = capture_one(d, loc, screen)
                    except Exception as e:
                        print(f"  [FAIL] {d}-{loc} {screen}: ERROR {e}", flush=True)
                        res[screen] = False
                write_phase(0)
                summary[f"{d}/{loc}"] = res
            except Exception as e:
                print(f"  ERROR: {e}", flush=True)
                summary[f"{d}/{loc}"] = {s: False for s in (["glance"] if do_glance else []) + screens}

    write_phase(0)

    print("\n======== SUMMARY ========", flush=True)
    fails = 0
    for key, res in summary.items():
        for screen, ok in res.items():
            mark = "PASS" if ok else "FAIL"
            if not ok:
                fails += 1
            print(f"{mark}  {key:14s}  {screen}", flush=True)
    print(f"fails={fails}", flush=True)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
