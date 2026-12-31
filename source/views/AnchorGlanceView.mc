import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

(:glance)
//! Compact glance preview in the watch glance list.
//! Opens the full watch-app; this view does not run GPS monitoring.
//!
//! Keep this file glance-safe: do not call non-(:glance) modules (LayoutSafe,
//! UiColors, AnchorMonitor, …) or the glance process crashes.
class AnchorGlanceView extends WatchUi.GlanceView {

    public function initialize() {
        GlanceView.initialize();
    }

    (:colorDisplay)
    private function textMaxWidth(dcWidth as Number) as Number {
        return dcWidth - 4;
    }

    //! Instinct MIP: leave the top-right subscreen clear for left-aligned text.
    (:monoDisplay)
    private function textMaxWidth(dcWidth as Number) as Number {
        return (dcWidth * 58) / 100;
    }

    private var _textX as Number = 2;
    private var _titleMaxW as Number = 40;

    //! Half-width of the round screen chord at screen row y.
    (:colorDisplay)
    private function chordHalf(screenW as Number, y as Number) as Float {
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

    //! Round colour glances: the content Dc is inset from the screen, and
    //! titleY is Dc-local. Fit the title to the visible chord at that row
    //! and shift x right when the default origin would sit outside the
    //! circle (fenix 8 otherwise paints a clipped "Anchor Point").
    (:colorDisplay)
    private function layoutGlanceTitle(dc as Dc, titleY as Number) as Void {
        var x = 2;
        var maxW = textMaxWidth(dc.getWidth());
        var settings = System.getDeviceSettings();
        if (settings.screenShape == System.SCREEN_SHAPE_ROUND) {
            var screenW = settings.screenWidth;
            var screenH = settings.screenHeight;
            var dcW = dc.getWidth();
            // Dc origin is not available at runtime. screenW-dcW is the
            // right-aligned estimate; real origins sit a little further
            // left (right margin up to ~screenW/16). Use the low estimate
            // for the left chord and the high estimate for the right chord.
            var slack = screenW / 16;
            var contentLeftLow = screenW - dcW - slack;
            if (contentLeftLow < 0) {
                contentLeftLow = 0;
            }
            var contentLeftHigh = screenW - dcW;
            if (contentLeftHigh < 0) {
                contentLeftHigh = 0;
            }
            // titleY is Dc-local. The glance title sits near 10% of screen
            // height on round faces; using local titleY as screen Y is too
            // close to the pole and drops "Anchor Point" on small rounds.
            var absY = screenH * 10 / 100;
            if (absY < titleY) {
                absY = titleY;
            }
            var half = chordHalf(screenW, absY);
            var r = screenW / 2;
            var visLeft = r - half;
            var visRight = r + half;
            var pad = 4;
            var minX = (visLeft + pad - contentLeftLow).toNumber();
            if (minX > x) {
                x = minX;
            }
            var rightLimit = (visRight - pad - contentLeftHigh).toNumber();
            var chordW = rightLimit - x;
            if (chordW < 40) {
                chordW = 40;
            }
            if (chordW < maxW) {
                maxW = chordW;
            }
            var dcLimit = dcW - x - 2;
            if (dcLimit < maxW) {
                maxW = dcLimit;
            }
        }
        _textX = x;
        _titleMaxW = maxW;
    }

    (:monoDisplay)
    private function layoutGlanceTitle(dc as Dc, titleY as Number) as Void {
        _textX = 2;
        _titleMaxW = textMaxWidth(dc.getWidth());
    }

    //! Glance list chrome is dark on supported products (system text is white).
    //! Keep white so Instinct 1-bit stays readable on the black glance strip;
    //! do not paint our own background (that hid the system selection highlight).
    (:colorDisplay)
    private function glanceForeground() as Number {
        return Graphics.COLOR_WHITE;
    }

    (:monoDisplay)
    private function glanceForeground() as Number {
        return Graphics.COLOR_WHITE;
    }

    public function onUpdate(dc as Dc) as Void {
        var height = dc.getHeight();
        var titleY = height * 8 / 100;
        layoutGlanceTitle(dc, titleY);
        var x = _textX;
        var maxW = _titleMaxW;

        if (WatchUi has :getSubscreen) {
            var ss = WatchUi.getSubscreen();
            if (ss != null && ss.y < (height / 2)) {
                var limit = ss.x - x - 4;
                if (limit > 40 && limit < maxW) {
                    maxW = limit;
                }
            }
        }

        // Erase prior glance pixels without an opaque fill so the system
        // background / selection highlight shows through the text area.
        // (Painting COLOR_BLACK here clipped the grey highlight on newer
        // AMOLED glance lists such as Forerunner 965.)
        dc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        dc.clear();

        var titleFont = Graphics.FONT_TINY;
        if (Graphics has :FONT_GLANCE) {
            titleFont = Graphics.FONT_GLANCE;
        }

        var fg = glanceForeground();
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        // GlanceTitle may be shortened on small/subscreen faces; AppName stays
        // "Anchor Point" for the store/manifest product name.
        // Prefer dropping a whole trailing word (→ "Anchor") over mid-word
        // truncation ("Anchor Poin") when the visible round chord is narrow
        // (venu3 title sits above the equator).
        var title = WatchUi.loadResource(Rez.Strings.GlanceTitle) as String;
        while (title.length() > 3 && dc.getTextWidthInPixels(title, titleFont) > maxW) {
            var cut = -1;
            var i = title.length() - 1;
            while (i > 0) {
                if (title.substring(i, i + 1).equals(" ")) {
                    cut = i;
                    break;
                }
                i--;
            }
            if (cut > 0) {
                title = title.substring(0, cut);
            } else {
                // Keep the first word intact; mid-word chops ("Anch") are worse
                // than a tight but complete "Anchor".
                break;
            }
        }
        dc.drawText(x, titleY, titleFont, title, Graphics.TEXT_JUSTIFY_LEFT);

        var radius = 50;
        var stored = Application.Properties.getValue("DefaultRadiusMeters");
        if (stored != null) {
            radius = stored as Number;
        }

        var touch = false;
        var settings = System.getDeviceSettings();
        if (settings has :isTouchScreen) {
            touch = settings.isTouchScreen;
        }
        var hintId = touch ? Rez.Strings.GlanceDetail : Rez.Strings.GlanceOpen;
        var hint = WatchUi.loadResource(hintId) as String;
        var radiusLine = radius.toString()
            + " "
            + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);

        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, height * 48 / 100, Graphics.FONT_XTINY, hint, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(x, height * 72 / 100, Graphics.FONT_XTINY, radiusLine, Graphics.TEXT_JUSTIFY_LEFT);
    }
}
