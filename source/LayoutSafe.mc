import Toybox.Graphics;
import Toybox.Lang;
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

        //! Y for line index when packing from the top with a fixed step.
        public function stackY(index as Number, step as Number) as Number {
            return top + (index * step);
        }

        //! Y for evenly spaced lines in the safe content band.
        //! Leaves a bottom pad so drawText (which paints downward) stays visible.
        public function lineY(index as Number, count as Number, gapPx as Number) as Number {
            if (count <= 1) {
                return top;
            }
            // drawText paints downward from Y — pad ≥ one XTINY line.
            // Small colour rounds need extra pad: the chord clips footer glyphs.
            var bottomPad = compact ? 16 : 18;
            if (smallRound) {
                // Content-band width is inset; ≤200 ≈ 218px face, else 240px.
                bottomPad = (width <= 200) ? 34 : 30;
            }
            if (bottomPad < gapPx) {
                bottomPad = gapPx;
            }
            var usable = height - bottomPad;
            if (usable < count) {
                usable = height;
            }
            return top + (usable * index) / (count - 1);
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
    function glanceTextMaxWidth(dcWidth as Number) as Number {
        return dcWidth - 4;
    }

    (:monoDisplay)
    function glanceTextMaxWidth(dcWidth as Number) as Number {
        return (dcWidth * 58) / 100;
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

        // Bottom of usable band: leave more of the round chord clear on small
        // colour faces so footer hints (MENU / Keep-open) stay above the curve.
        var bottomPct = 10;
        if (m.compact) {
            bottomPct = 14;
        } else if (m.smallRound) {
            bottomPct = (w <= 218) ? 18 : 16;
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
