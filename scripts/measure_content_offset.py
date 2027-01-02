#!/usr/bin/env python3
"""Measure vertical offset of drawn UI content vs watch-face centre.

Expects simulator window crops (from sim_ui_states.save_crop). Prefers the
authoritative LCD rect from each device's simulator.json (skin coordinates
match the top-left of the window crop). Falls back to a morphological dark
blob only when the device package / JSON is unavailable.

Reports how far the content-block centre sits above/below the face centre
(negative = above).
"""
from __future__ import annotations

import argparse
import csv
import json
import math
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

DEVICES_ROOT = Path(
    os.environ.get(
        "CONNECTIQ_DEVICES",
        str(Path.home() / ".Garmin" / "ConnectIQ" / "Devices"),
    )
)


def parse_name(path: Path) -> dict:
    stem = path.stem
    parts = stem.split("-")
    if len(parts) < 3:
        return {"device": stem, "lang": "?", "screen": "?"}
    return {"device": parts[0], "lang": parts[1], "screen": "-".join(parts[2:])}


def face_from_simulator_json(device: str, window_w: int, window_h: int):
    """Return (cx, cy, radius) from Devices/<device>/simulator.json, or None."""
    sim_path = DEVICES_ROOT / device / "simulator.json"
    if not sim_path.is_file():
        return None
    try:
        data = json.loads(sim_path.read_text())
        loc = data["display"]["location"]
        x, y, w, h = float(loc["x"]), float(loc["y"]), float(loc["width"]), float(loc["height"])
    except (KeyError, TypeError, ValueError, json.JSONDecodeError):
        return None

    # Window crop is normally the device skin at native pixels (top-left) plus
    # a bottom status bar and sometimes letterbox chrome. Only width-scale the
    # LCD rect when the skin itself is wider than the crop (rare downscale).
    skin = DEVICES_ROOT / device / f"{device}.png"
    if skin.is_file():
        sw, sh = Image.open(skin).size
        if sw > 0 and window_w + 8 < sw:
            scale = window_w / float(sw)
            x *= scale
            y *= scale
            w *= scale
            h *= scale

    if y + h > window_h * 0.98 or x + w > window_w * 1.02:
        # Geometry does not fit this crop — caller should fall back.
        return None
    return x + w / 2.0, y + h / 2.0, min(w, h) / 2.0


def find_face(arr: np.ndarray) -> tuple[float, float, float]:
    """Fallback: (cx, cy, radius) for the watch LCD in a simulator window crop."""
    h, w = arr.shape[:2]
    gray = arr.mean(axis=2)
    mask = (gray < 35).astype(np.uint8) * 255
    # Drop simulator chrome / status bar.
    mask[int(h * 0.80) :, :] = 0
    mask[:8, :] = 0
    # Also treat strongly red alarm/outside chrome as "face fill".
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    red = (r > 120) & (g < r * 0.55) & (b < r * 0.55) & ((r - g) > 40)
    mask[red] = 255

    pil = Image.fromarray(mask, mode="L")
    pil = pil.filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.MinFilter(15))
    closed = np.asarray(pil) > 128

    scale = 2
    c = closed[::scale, ::scale]
    ch, cw = c.shape
    visited = np.zeros_like(c, dtype=bool)
    best = None
    for y in range(ch):
        for x in range(cw):
            if not c[y, x] or visited[y, x]:
                continue
            stack = [(y, x)]
            visited[y, x] = True
            cells = []
            while stack:
                cy, cx = stack.pop()
                cells.append((cy, cx))
                for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < ch and 0 <= nx < cw and c[ny, nx] and not visited[ny, nx]:
                        visited[ny, nx] = True
                        stack.append((ny, nx))
            if best is None or len(cells) > best[0]:
                best = (len(cells), cells)

    if best is None or best[0] < 80:
        side = min(w, h) * 55 // 100
        return w / 2.0, h * 0.48, side / 2.0

    ys = np.array([p[0] for p in best[1]]) * scale
    xs = np.array([p[1] for p in best[1]]) * scale
    cx = float((xs.min() + xs.max()) / 2)
    cy = float((ys.min() + ys.max()) / 2)
    d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2)
    radius = float(np.percentile(d, 99))
    short = float(min(w, h))
    if radius < 40 or radius > short * 0.42:
        refined = _refine_face_circle(gray, red, short)
        if refined is not None:
            return refined
        side = min(w, h) * 55 // 100
        return w / 2.0, h * 0.48, side / 2.0
    return cx, cy, radius


def _refine_face_circle(
    gray: np.ndarray, red: np.ndarray, short: float
) -> tuple[float, float, float] | None:
    step = 4
    g = gray[::step, ::step]
    rd = red[::step, ::step]
    h, w = g.shape
    short_s = short / step
    lcd = (g < 35) | rd
    best = None
    yy, xx = np.ogrid[:h, :w]
    for r in range(max(8, int(short_s * 0.22)), int(short_s * 0.38) + 1, 2):
        r2_in = (r * 0.75) ** 2
        r2_lo = (r * 1.0) ** 2
        r2_hi = (r * 1.12) ** 2
        for cy in range(int(h * 0.28), int(h * 0.58), 3):
            for cx in range(int(w * 0.35), int(w * 0.65), 3):
                d2 = (xx - cx) ** 2 + (yy - cy) ** 2
                interior = d2 <= r2_in
                ring = (d2 <= r2_hi) & (d2 >= r2_lo)
                if not interior.any() or not ring.any():
                    continue
                dark = float(lcd[interior].mean())
                rim = float((g[ring] > 50).mean())
                score = dark * 2.5 + rim
                if best is None or score > best[0]:
                    best = (score, float(cx * step), float(cy * step), float(r * step), dark, rim)
    if best is None or best[4] < 0.55:
        return None
    return best[1], best[2], best[3]


def content_bbox(
    arr: np.ndarray, cx: float, cy: float, radius: float
) -> tuple[int, int, int, int] | None:
    h, w = arr.shape[:2]
    yy, xx = np.ogrid[:h, :w]
    inside = (xx - cx) ** 2 + (yy - cy) ** 2 <= (radius * 0.90) ** 2
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    bg_black = (r < 28) & (g < 28) & (b < 28)
    bg_red = (r > 120) & (g < r * 0.55) & (b < r * 0.55) & ((r - g) > 40)
    content = inside & ~bg_black & ~bg_red & (lum > 95)
    rows = [y for y in range(h) if int(content[y].sum()) >= 10]
    # Ignore sparse bezel ticks: keep only dense vertical clusters.
    keep: list[int] = []
    i = 0
    while i < len(rows):
        j = i
        while j + 1 < len(rows) and rows[j + 1] <= rows[j] + 2:
            j += 1
        if j - i + 1 >= 4:
            keep.extend(rows[i : j + 1])
        i = j + 1
    if len(keep) < 2:
        content = inside & ~bg_black & ~bg_red & (lum > 55)
        rows = [y for y in range(h) if int(content[y].sum()) >= 6]
        keep = []
        i = 0
        while i < len(rows):
            j = i
            while j + 1 < len(rows) and rows[j + 1] <= rows[j] + 2:
                j += 1
            if j - i + 1 >= 3:
                keep.extend(rows[i : j + 1])
            i = j + 1
    if len(keep) < 2:
        return None
    y0, y1 = keep[0], keep[-1]
    xs = np.where(content[y0 : y1 + 1].any(axis=0))[0]
    if len(xs) < 2:
        return None
    return int(xs.min()), int(y0), int(xs.max()), int(y1)


def measure_one(path: Path, debug_dir: Path | None = None) -> dict:
    im = Image.open(path).convert("RGB")
    arr = np.asarray(im)
    h, w = arr.shape[:2]
    meta = parse_name(path)
    face_src = "fallback"
    sim_face = face_from_simulator_json(meta["device"], w, h)
    if sim_face is not None:
        cx, cy, radius = sim_face
        face_src = "simulator.json"
    else:
        cx, cy, radius = find_face(arr)

    bbox = content_bbox(arr, cx, cy, radius)
    face_h = radius * 2
    out = {
        "file": str(path),
        "face_src": face_src,
        "face_cx": round(cx, 1),
        "face_cy": round(cy, 1),
        "face_radius": round(radius, 1),
        "face_height": round(face_h, 1),
        "bbox": None,
        "content_cy": None,
        "offset_px": None,
        "offset_pct": None,
        "top_gap": None,
        "bottom_gap": None,
        "ok": False,
    }
    if bbox is None:
        return out
    x0, y0, x1, y1 = bbox
    content_cy = (y0 + y1) / 2.0
    offset_px = content_cy - cy  # negative = above centre
    offset_pct = 100.0 * offset_px / face_h
    out.update(
        {
            "bbox": [x0, y0, x1, y1],
            "content_cy": round(content_cy, 1),
            "offset_px": round(offset_px, 1),
            "offset_pct": round(offset_pct, 2),
            "top_gap": round(y0 - (cy - radius), 1),
            "bottom_gap": round((cy + radius) - y1, 1),
            "ok": True,
        }
    )
    if debug_dir is not None:
        debug_dir.mkdir(parents=True, exist_ok=True)
        dbg = arr.copy()
        for angle in range(0, 360, 2):
            rad = math.radians(angle)
            x = int(cx + radius * math.cos(rad))
            y = int(cy + radius * math.sin(rad))
            if 0 <= x < dbg.shape[1] and 0 <= y < dbg.shape[0]:
                dbg[y, x] = (0, 255, 255)
        dbg[y0 : y1 + 1, x0] = (255, 255, 0)
        dbg[y0 : y1 + 1, x1] = (255, 255, 0)
        dbg[y0, x0 : x1 + 1] = (255, 255, 0)
        dbg[y1, x0 : x1 + 1] = (255, 255, 0)
        icy = int(cy)
        if 0 <= icy < dbg.shape[0]:
            dbg[icy, max(0, int(cx) - 12) : min(dbg.shape[1], int(cx) + 13)] = (0, 255, 0)
        ccy = int(content_cy)
        if 0 <= ccy < dbg.shape[0]:
            dbg[ccy, max(0, int(cx) - 12) : min(dbg.shape[1], int(cx) + 13)] = (255, 0, 255)
        Image.fromarray(dbg).save(debug_dir / f"debug-{path.name}")
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("dir", type=Path)
    ap.add_argument("--glob", default="*.png")
    ap.add_argument("--csv", type=Path, default=None)
    ap.add_argument("--json", type=Path, default=None)
    ap.add_argument("--debug-dir", type=Path, default=None)
    args = ap.parse_args()

    files = sorted(args.dir.glob(args.glob))
    files = [f for f in files if not f.name.startswith("_") and not f.name.startswith("debug-")]
    rows = []
    for f in files:
        meta = parse_name(f)
        m = measure_one(f, args.debug_dir)
        row = {**meta, **m}
        rows.append(row)
        mark = "OK" if row["ok"] else "MISS"
        print(
            f"{mark}  {meta['device']:22s} {meta['lang']:3s} {meta['screen']:16s} "
            f"[{row['face_src']}] offset={row['offset_px']}px ({row['offset_pct']}%)",
            flush=True,
        )

    if args.csv:
        args.csv.parent.mkdir(parents=True, exist_ok=True)
        fields = [
            "device",
            "lang",
            "screen",
            "face_src",
            "offset_px",
            "offset_pct",
            "top_gap",
            "bottom_gap",
            "face_height",
            "content_cy",
            "face_cy",
            "bbox",
            "file",
            "ok",
        ]
        with args.csv.open("w", newline="") as fh:
            w = csv.DictWriter(fh, fieldnames=fields, extrasaction="ignore")
            w.writeheader()
            for r in rows:
                w.writerow(r)
        print(f"Wrote {args.csv}", flush=True)

    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(rows, indent=2))
        print(f"Wrote {args.json}", flush=True)

    ok = [r for r in rows if r["ok"]]
    if ok:
        pcts = [abs(r["offset_pct"]) for r in ok]
        print(
            f"n={len(ok)}  mean|offset|={sum(pcts)/len(pcts):.2f}%  "
            f"max|offset|={max(pcts):.2f}%",
            flush=True,
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
