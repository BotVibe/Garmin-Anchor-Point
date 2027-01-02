import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

//! Safe drawing metrics that keep text off Instinct-style subscreens
//! and out of the bezel. Call once per onUpdate from the view Dc.
//!
//! Note: WatchUi.getSubscreen() may return null for "virtual" subscreens on
//! some products/simulator builds; compact faces (≤180px) always reserve the
//! known top-right circle and keep the content band left of that column.
module LayoutSafe {

    class Metrics {
        public var left as Number = 0;
        public var top as Number = 0;
        public var width as Number = 0;
        public var height as Number = 0;
        public var cx as Number = 0;
        public var hasSubscreen as Boolean = false;
        public var compact as Boolean = false;
        //! Colour round faces ≤240px: tighter chord — larger bottom pad + short copy.
        public var smallRound as Boolean = false;
        //! Colour round AMOLED-class faces ≥360px: taller XTINY, narrower footer chord.
        public var largeRound as Boolean = false;

        //! Y for line index when packing from the top with a fixed step.
        //! drawText Y is the top of the glyph (no VCENTER).
        public function stackY(index as Number, step as Number) as Number {
            return top + (index * step);
        }

        //! Y for evenly spaced lines centred in the safe content band.
        //! Returns the vertical centre of each line — draw with
        //! TEXT_JUSTIFY_CENTER | TEXT_JUSTIFY_VCENTER.
        //! Prefer lineCenterY() when font heights differ (title vs XTINY footer).
        public function lineY(index as Number, count as Number, gapPx as Number) as Number {
            if (count <= 1) {
                return top + (height / 2);
            }
            // Symmetric edge pad so the first/last glyph boxes stay inside the
            // band (VCENTER extends ~half a line above/below Y). Previously a
            // bottom-only pad + top-aligned drawText biased the block upward.
            var edgePad = compact ? 8 : 10;
            if (smallRound) {
                edgePad = (width <= 200) ? 17 : 15;
            } else if (largeRound) {
                // AMOLED XTINY ~28–36px; keep half-glyph clear of the chord.
                edgePad = 20;
            }
            if (edgePad < gapPx) {
                edgePad = gapPx;
            }
            var usable = height - (2 * edgePad);
            if (usable < count) {
                usable = height;
                edgePad = 0;
            }
            return top + edgePad + (usable * index) / (count - 1);
        }

        //! Vertically centre a stack of lines with known fonts inside the safe band.
        //! Returns the VCENTER Y for `index`. `gapPx` is extra space between glyph boxes.
        //! This avoids the upward bias from pairing a tall title with short footers
        //! when only line centres are spaced evenly.
        public function lineCenterY(dc as Dc, fonts as Array, index as Number, gapPx as Number) as Number {
            var count = fonts.size();
            if (count <= 0) {
                return top + (height / 2);
            }
            var total = 0;
            var i = 0;
            for (i = 0; i < count; i++) {
                var fh = dc.getFontHeight(fonts[i]);
                if (fh < 12) {
                    fh = 12;
                }
                total += fh;
                if (i < count - 1) {
                    total += gapPx;
                }
            }
            var margin = 4;
            if (largeRound) {
                margin = 8;
            } else if (smallRound) {
                margin = 6;
            }
            var start = top + ((height - total) / 2);
            if (start < top + margin) {
                start = top + margin;
            }
            if (start + total > top + height - margin) {
                start = top + height - margin - total;
                if (start < top) {
                    start = top;
                }
            }
            var y = start;
            for (i = 0; i < index; i++) {
                var stepH = dc.getFontHeight(fonts[i]);
                if (stepH < 12) {
                    stepH = 12;
                }
                y += stepH + gapPx;
            }
            var selfH = dc.getFontHeight(fonts[index]);
            if (selfH < 12) {
                selfH = 12;
            }
            return y + (selfH / 2);
        }

        //! VCENTER Ys for `fonts`, with the last line chord-fitted then the
        //! preceding lines slid so the block mid stays near the band mid.
        //! Never lets the fitted footer overlap the line above it.
        public function lineCentersFitted(dc as Dc, fonts as Array, gapPx as Number, lastText as String) as Array {
            var count = fonts.size();
            var ys = [] as Array;
            var i = 0;
            for (i = 0; i < count; i++) {
                ys.add(lineCenterY(dc, fonts, i, gapPx));
            }
            if (count <= 1) {
                return ys;
            }
            var lastFont = fonts[count - 1] as Graphics.FontDefinition;
            var prevFont = fonts[count - 2] as Graphics.FontDefinition;
            var firstFont = fonts[0] as Graphics.FontDefinition;
            var lastH = dc.getFontHeight(lastFont);
            if (lastH < 12) {
                lastH = 12;
            }
            var prevH = dc.getFontHeight(prevFont);
            if (prevH < 12) {
                prevH = 12;
            }
            var firstH = dc.getFontHeight(firstFont);
            if (firstH < 12) {
                firstH = 12;
            }

            var idealLast = ys[count - 1] as Number;
            var fitted = fitCenteredY(dc, idealLast, lastFont, lastText);
            // Keep a full glyph gap above the footer even if the chord wants it higher.
            var minLast = (ys[count - 2] as Number) + (prevH / 2) + gapPx + (lastH / 2);
            if (fitted < minLast) {
                fitted = minLast;
            }
            var delta = idealLast - fitted;
            if (delta > 1) {
                // Footer rose — slide only the lines above it down by half so the
                // block mid stays near centre without a second fit into the gap.
                var shift = delta / 2;
                for (i = 0; i < count - 1; i++) {
                    ys[i] = (ys[i] as Number) + shift;
                }
                minLast = (ys[count - 2] as Number) + (prevH / 2) + gapPx + (lastH / 2);
                fitted = fitted + shift;
                if (fitted < minLast) {
                    fitted = minLast;
                }
            }
            ys[count - 1] = fitted;

            // Final nudge of the upper lines only if the block mid drifted.
            var blockTop = (ys[0] as Number) - (firstH / 2);
            var blockBot = (ys[count - 1] as Number) + (lastH / 2);
            var blockMid = (blockTop + blockBot) / 2;
            var bandMid = top + (height / 2);
            var midShift = bandMid - blockMid;
            if (midShift > 2 || midShift < -2) {
                for (i = 0; i < count - 1; i++) {
                    ys[i] = (ys[i] as Number) + midShift;
                }
                minLast = (ys[count - 2] as Number) + (prevH / 2) + gapPx + (lastH / 2);
                if ((ys[count - 1] as Number) < minLast) {
                    ys[count - 1] = minLast;
                }
            }
            return ys;
        }

        //! Raise a vertically-centred line until its glyph box fits the chord.
        //! `y` is the text centre (TEXT_JUSTIFY_VCENTER).
        public function fitCenteredY(dc as Dc, y as Number, font as Graphics.FontDefinition, text as String) as Number {
            if (!LayoutSafe.screenIsRound()) {
                return y;
            }
            var screenW = dc.getWidth();
            var fontH = dc.getFontHeight(font);
            if (fontH < 12) {
                fontH = 12;
            }
            var textW = dc.getTextWidthInPixels(text, font);
            var pad = 10;
            var guard = 0;
            var halfH = fontH / 2;
            while ((y - halfH > top) && (guard < 80)) {
                var row = y + halfH;
                if (row > screenW - 2) {
                    row = screenW - 2;
                }
                var half = LayoutSafe.chordHalf(screenW, row);
                var visW = ((half * 2.0) - pad).toNumber();
                if (textW <= visW) {
                    break;
                }
                y -= 2;
                guard += 1;
            }
            return y;
        }

        //! Raise a top-aligned line (packTop / stackY) until glyphs fit the chord.
        public function fitTopY(dc as Dc, y as Number, font as Graphics.FontDefinition, text as String) as Number {
            if (!LayoutSafe.screenIsRound()) {
                return y;
            }
            var screenW = dc.getWidth();
            var fontH = dc.getFontHeight(font);
            if (fontH < 12) {
                fontH = 12;
            }
            var textW = dc.getTextWidthInPixels(text, font);
            var pad = 10;
            var guard = 0;
            while ((y > top) && (guard < 80)) {
                var row = y + fontH - 1;
                if (row > screenW - 2) {
                    row = screenW - 2;
                }
                var half = LayoutSafe.chordHalf(screenW, row);
                var visW = ((half * 2.0) - pad).toNumber();
                if (textW <= visW) {
                    break;
                }
                y -= 2;
                guard += 1;
            }
            return y;
        }
    }

    (:colorDisplay)
    function reservedTop(dcHeight as Number) as Number {
        return 0;
    }

    //! Instinct MIP semi-octagon: ~62px (176) / ~54px (156) circle at y=0.
    (:monoDisplay)
    function reservedTop(dcHeight as Number) as Number {
        return (dcHeight * 40) / 100;
    }

    (:colorDisplay)
    function colourSmallRound(dcWidth as Number) as Boolean {
        return dcWidth <= 240;
    }

    (:monoDisplay)
    function colourSmallRound(dcWidth as Number) as Boolean {
        return false;
    }

    (:colorDisplay)
    function colourLargeRound(dcWidth as Number) as Boolean {
        return dcWidth >= 360;
    }

    (:monoDisplay)
    function colourLargeRound(dcWidth as Number) as Boolean {
        return false;
    }

    (:colorDisplay)
    function screenIsRound() as Boolean {
        return System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
    }

    (:monoDisplay)
    function screenIsRound() as Boolean {
        return false;
    }

    //! Half-width of the round screen chord at screen row y.
    (:colorDisplay)
    function chordHalf(screenW as Number, y as Number) as Float {
        var r = screenW / 2;
        if (y < 1) {
            y = 1;
        }
        if (y > screenW - 2) {
            y = screenW - 2;
        }
        var dy = r - y;
        var under = (r * r) - (dy * dy);
        if (under < 1) {
            return 0.0;
        }
        return Math.sqrt(under.toFloat());
    }

    (:monoDisplay)
    function chordHalf(screenW as Number, y as Number) as Float {
        return (screenW / 2).toFloat();
    }

    (:colorDisplay)
    function glanceTextMaxWidth(dcWidth as Number) as Number {
        return dcWidth - 4;
    }

    (:monoDisplay)
    function glanceTextMaxWidth(dcWidth as Number) as Number {
        return (dcWidth * 58) / 100;
    }

    //! Horizontal + vertical centre justify for lineY layouts.
    //! Bitwise OR of justify flags is a Number on the CIQ type checker.
    function centerText() as Number {
        return Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    }

    function forDc(dc as Dc) as Metrics {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = new Metrics();

        var inset = (w < 200) ? 6 : (w * 5) / 100;
        m.left = inset;
        m.top = inset;
        m.width = w - (2 * inset);
        m.height = h - (2 * inset);
        m.compact = (w <= 180) || (h <= 180);
        m.smallRound = colourSmallRound(w);
        m.largeRound = colourLargeRound(w);

        var below = reservedTop(h);
        // Belt-and-suspenders: compact Instinct faces always reserve ~40% even if
        // the monoDisplay annotation path is wrong or getSubscreen is null.
        if (m.compact) {
            var force = (h * 40) / 100;
            if (force > below) {
                below = force;
            }
        }

        var subLeft = w; // right edge of usable text when avoiding the circle column
        if (WatchUi has :getSubscreen) {
            var ss = WatchUi.getSubscreen();
            if (ss != null) {
                var apiBelow = ss.y + ss.height + 4;
                if (apiBelow > below) {
                    below = apiBelow;
                }
                if (ss.x > inset + 40) {
                    subLeft = ss.x - 2;
                }
            }
        }
        // Known Instinct layout when API is null: circle starts ~64% across.
        if (m.compact && subLeft >= w) {
            subLeft = (w * 62) / 100;
        }

        if (below > m.top) {
            m.hasSubscreen = true;
            m.top = below;
        }

        // If content still sits beside the circle (rare: top < circle bottom),
        // keep the glyph box left of that column. Once we pack fully below the
        // circle, use the full inset width so long DE/FR lines are not clipped
        // against the left bezel by a too-narrow left column.
        var circleBottom = below;
        if (m.compact && (m.top < circleBottom - 2) && (subLeft < w - inset)) {
            var safeW = subLeft - m.left;
            if (safeW < 70) {
                safeW = (w * 55) / 100;
            }
            m.width = safeW;
        }

        // Bottom of usable band: leave the round chord clear so footer hints
        // (MENU / Keep-open) stay above the curve. Keep top/bottom insets
        // similar on large colour rounds so the band centre stays near the
        // screen centre; fitCenteredY still lifts long footers if needed.
        var bottomPct = 10;
        if (m.compact) {
            bottomPct = 14;
        } else if (m.smallRound) {
            bottomPct = (w <= 218) ? 18 : 16;
        } else if (m.largeRound) {
            // Was 18% in 2.2.3 (with 5% top inset) → ~6.5% upward band bias on
            // 454px AMOLED. Symmetric ~10% matches mid-size colour rounds;
            // fitCenteredY + VCENTER keep MENU/Keep-open inside the chord.
            bottomPct = 10;
            var topPct = 10;
            var topInset = (h * topPct) / 100;
            if (topInset > m.top) {
                m.top = topInset;
            }
        }
        var bottom = h - ((h * bottomPct) / 100);
        if (bottom <= m.top + 24) {
            bottom = h - 8;
        }
        m.height = bottom - m.top;
        m.cx = m.left + (m.width / 2);
        return m;
    }
}
