#!/usr/bin/env python3
"""Measure vertical offset of drawn UI content vs watch-face centre.

Expects simulator window crops (from sim_ui_states.save_crop). Finds the
round LCD via a morphologically closed dark blob, then the bbox of UI-coloured
pixels inside it, and reports how far the content-block centre sits above/below
the face centre (negative = above).
"""
from __future__ import annotations

import argparse
import csv
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


def find_face(arr: np.ndarray) -> tuple[float, float, float]:
    """Return (cx, cy, radius) for the watch LCD in a simulator window crop."""
    h, w = arr.shape[:2]
    gray = arr.mean(axis=2)
    mask = (gray < 35).astype(np.uint8) * 255
    # Drop simulator chrome / status bar.
    mask[int(h * 0.80) :, :] = 0
    mask[: 8, :] = 0
    # Also treat strongly red alarm/outside chrome as "face fill" so mute/alarm
    # screens still form a blob (red is not dark).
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
        # Fallback: central square (old sim_ui_states face_crop heuristic).
        side = min(w, h) * 55 // 100
        return w / 2.0, h * 0.48, side / 2.0

    ys = np.array([p[0] for p in best[1]]) * scale
    xs = np.array([p[1] for p in best[1]]) * scale
    cx = float((xs.min() + xs.max()) / 2)
    cy = float((ys.min() + ys.max()) / 2)
    d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2)
    radius = float(np.percentile(d, 99))
    # Reject blobs that swallow the whole window (some AMOLED skins have large
    # dark chrome). Prefer a face diameter ~45–75% of the short window side.
    short = float(min(w, h))
    if radius < 40 or radius > short * 0.42:
        # Refine: scan for a dark disc of plausible radius near the window centre.
        refined = _refine_face_circle(gray, red, short)
        if refined is not None:
            return refined
        side = min(w, h) * 55 // 100
        return w / 2.0, h * 0.48, side / 2.0
    return cx, cy, radius


def _refine_face_circle(
    gray: np.ndarray, red: np.ndarray, short: float
) -> tuple[float, float, float] | None:
    # Downsample for speed; scale results back.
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
    inside = (xx - cx) ** 2 + (yy - cy) ** 2 <= (radius * 0.88) ** 2
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # UI text / icons: bright enough to leave the bg (black or red).
    # Exclude near-black and pure red fill. Ignore sparse bezel ticks by
    # requiring several content pixels on a row.
    bg_black = (r < 28) & (g < 28) & (b < 28)
    bg_red = (r > 120) & (g < r * 0.55) & (b < r * 0.55) & ((r - g) > 40)
    content = inside & ~bg_black & ~bg_red & (lum > 90)
    rows = [y for y in range(h) if int(content[y].sum()) >= 8]
    if len(rows) < 2:
        content = inside & ~bg_black & ~bg_red & (lum > 55)
        rows = [y for y in range(h) if int(content[y].sum()) >= 6]
    if len(rows) < 2:
        return None
    y0, y1 = rows[0], rows[-1]
    xs = np.where(content[y0 : y1 + 1].any(axis=0))[0]
    if len(xs) < 2:
        return None
    return int(xs.min()), int(y0), int(xs.max()), int(y1)


def measure_one(path: Path, debug_dir: Path | None = None) -> dict:
    im = Image.open(path).convert("RGB")
    arr = np.asarray(im)
    cx, cy, radius = find_face(arr)
    bbox = content_bbox(arr, cx, cy, radius)
    face_h = radius * 2
    out = {
        "file": str(path),
        "face_cx": round(cx, 1),
        "face_cy": round(cy, 1),
        "face_radius": round(radius, 1),
        "face_height": round(face_h, 1),
        "bbox": None,
        "content_cy": None,
        "offset_px": None,
        "offset_pct": None,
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


def parse_name(path: Path) -> dict:
    stem = path.stem
    parts = stem.split("-")
    if len(parts) < 3:
        return {"device": stem, "lang": "?", "screen": "?"}
    return {"device": parts[0], "lang": parts[1], "screen": "-".join(parts[2:])}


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
            f"offset={row['offset_px']}px ({row['offset_pct']}%)",
            flush=True,
        )

    if args.csv:
        args.csv.parent.mkdir(parents=True, exist_ok=True)
        fields = [
            "device",
            "lang",
            "screen",
            "offset_px",
            "offset_pct",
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
