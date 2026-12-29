#!/usr/bin/env python3
"""Static layout budget check for eng/deu/fre on-watch strings.

Estimates pixel width with a conservative monospace-ish budget and fails if
hint/title/menu strings would exceed the usable width on round 260px (fenix7),
round 454px (venu3), or Instinct semi-octagon 176×176 (family overrides).
"""
from __future__ import annotations

import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCALES = {
    "eng": ROOT / "resources/strings/strings.xml",
    "deu": ROOT / "resources-deu/strings/strings.xml",
    "fre": ROOT / "resources-fre/strings/strings.xml",
}
# Instinct short/GPS overrides (device family).
FAMILY_OVERRIDES = {
    "eng": ROOT / "resources-semioctagon-176x176/strings/strings.xml",
    "deu": ROOT / "resources-semioctagon-176x176-deu/strings/strings.xml",
    "fre": ROOT / "resources-semioctagon-176x176-fre/strings/strings.xml",
}

PX = {"xtiny": 7.0, "tiny": 8.5, "small": 10.0, "medium": 12.0}

# Colour / large watches: full default wording.
COLOR_DEVICES = {
    "fenix7": 260 * 0.72,
    "venu3": 454 * 0.72,
}
# Instinct semi-octagon: family overrides. Content packs below the subscreen
# so nearly full width is usable; glance AppName uses a tighter check.
INSTINCT_DEVICES = {
    "instinct3solar45mm": 176 * 0.82,
}
INSTINCT_GLANCE_WIDTH = 176 * 0.58

WATCH_BUDGET = {
    "TitleSetup": "small",
    "TitleMonitor": "tiny",
    "TitleAlarm": "medium",
    "AlarmBody": "tiny",
    "HintSetAnchor": "xtiny",
    "HintChangeRadius": "xtiny",
    "HintKeepOpen": "xtiny",
    "HintMonitorMenu": "xtiny",
    "HintAlarmAck": "xtiny",
    "HintAlarmRadius": "xtiny",
    "HintAlarmMenu": "xtiny",
    "HintAlarmMuted": "xtiny",
    "NeedGps": "xtiny",
    "GlanceDetail": "xtiny",
    "GlanceOpen": "xtiny",
    "GlanceTitle": "tiny",
    "AppName": "tiny",
    "StatusOk": "medium",
    "StatusWarn": "medium",
}

LIST_BUDGET = {
    "MenuEnd": "tiny",
    "MenuCancel": "tiny",
    "MenuStopTitle": "tiny",
    "MenuRadius": "tiny",
    "SettingRadiusTitle": "tiny",
    "SettingAlarmModeTitle": "tiny",
    "AlarmModeBoth": "tiny",
    "AlarmModeTone": "tiny",
    "AlarmModeVibrate": "tiny",
}
LIST_WIDTH = {"fenix7": 220.0, "venu3": 360.0}


def load_strings(path: Path) -> dict[str, str]:
    tree = ET.parse(path)
    out: dict[str, str] = {}
    for el in tree.getroot().iter("string"):
        sid = el.get("id")
        if not sid:
            continue
        text = "".join(el.itertext())
        text = text.replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">")
        out[sid] = text
    return out


def est_width(text: str, font: str) -> float:
    return len(text) * PX[font]


def main() -> int:
    fail = 0

    def check(
        loc: str,
        strings: dict[str, str],
        budget_map: dict[str, str],
        widths: dict[str, float],
        kind: str,
    ) -> None:
        nonlocal fail
        for sid, font in sorted(budget_map.items()):
            if sid not in strings:
                print(f"  FAIL missing {sid}")
                fail += 1
                continue
            text = strings[sid]
            if not text.strip():
                print(f"  FAIL empty {sid}")
                fail += 1
                continue
            w = est_width(text, font)
            for device, budget in widths.items():
                if w > budget:
                    print(
                        f"  FAIL {kind} {device}: {sid}={text!r} ~{w:.0f}px > {budget:.0f}px ({font})"
                    )
                    fail += 1
                else:
                    print(f"  OK   {kind} {device}: {sid} ~{w:.0f}px / {budget:.0f}px")

    for loc, path in LOCALES.items():
        base = load_strings(path)
        print(f"== {loc} colour ({path.relative_to(ROOT)}) ==")
        check(loc, base, WATCH_BUDGET, COLOR_DEVICES, "watch")
        check(loc, base, LIST_BUDGET, LIST_WIDTH, "list")

        ov_path = FAMILY_OVERRIDES[loc]
        merged = dict(base)
        merged.update(load_strings(ov_path))
        print(f"== {loc} instinct ({ov_path.relative_to(ROOT)}) ==")
        check(loc, merged, WATCH_BUDGET, INSTINCT_DEVICES, "watch")
        # GlanceTitle must clear the top-right subscreen (left-aligned).
        # AppName stays "Anchor Point" for the store/manifest and is not drawn
        # in the glance strip on these faces.
        glance = merged.get("GlanceTitle", "")
        gw = est_width(glance, "tiny")
        if gw > INSTINCT_GLANCE_WIDTH:
            print(
                f"  FAIL glance instinct3solar45mm: GlanceTitle={glance!r} ~{gw:.0f}px > {INSTINCT_GLANCE_WIDTH:.0f}px"
            )
            fail += 1
        else:
            print(f"  OK   glance instinct3solar45mm: GlanceTitle ~{gw:.0f}px / {INSTINCT_GLANCE_WIDTH:.0f}px")
        app = merged.get("AppName", "")
        if app != "Anchor Point":
            print(f"  FAIL instinct AppName must stay 'Anchor Point', got {app!r}")
            fail += 1
        else:
            print("  OK   instinct AppName stays 'Anchor Point'")

    if fail:
        print(f"Layout budget check failed ({fail} issue(s)).", file=sys.stderr)
        return 1
    print("OK: watch/settings string layout budgets pass for eng/deu/fre.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
