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

    //! Round colour glances: the content Dc can be wider than the visible
    //! circle at the title row (venu3 content is ~303px while the chord
    //! there is ~205px). Cap title width to that chord so we drop a whole
    //! trailing word ("Anchor") instead of painting "Anchor Poin".
    (:colorDisplay)
    private function titleFitWidth(dc as Dc, titleY as Number, x as Number) as Number {
        var maxW = textMaxWidth(dc.getWidth());
        var settings = System.getDeviceSettings();
        if (settings.screenShape != System.SCREEN_SHAPE_ROUND) {
            return maxW;
        }
        var screenW = settings.screenWidth;
        var screenH = settings.screenHeight;
        var r = screenW / 2;
        // Glance content areas sit near the right of the icon column; estimate
        // the Dc origin as screenW - dcWidth (matches fenix/venu layouts within
        // ~15px and stays slightly conservative so a too-wide title is dropped
        // rather than clipped by the round edge).
        var contentLeft = screenW - dc.getWidth();
        if (contentLeft < 0) {
            contentLeft = 0;
        }
        // titleY is local to the glance Dc, not screen Y. Treating titleY
        // (~6–13) as absolute Y puts the chord at the pole and is far too
        // narrow — fr255s then drops "Anchor Point" even though it fits.
        // The glance title sits near 10% of screen height on round faces.
        var absY = screenH * 10 / 100;
        if (absY < titleY) {
            absY = titleY;
        }
        if (absY < 1) {
            absY = 1;
        }
        if (absY >= r) {
            return maxW;
        }
        var dy = r - absY;
        var under = (r * r) - (dy * dy);
        if (under <= 0) {
            return maxW;
        }
        var half = Math.sqrt(under.toFloat());
        var visRight = r + half;
        var chordW = (visRight - contentLeft - x - 4).toNumber();
        if (chordW < 40) {
            chordW = 40;
        }
        if (chordW < maxW) {
            maxW = chordW;
        }
        return maxW;
    }

    (:monoDisplay)
    private function titleFitWidth(dc as Dc, titleY as Number, x as Number) as Number {
        return textMaxWidth(dc.getWidth());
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
        var x = 2;
        var titleY = height * 8 / 100;
        var maxW = titleFitWidth(dc, titleY, x);

        if (WatchUi has :getSubscreen) {
            var ss = WatchUi.getSubscreen();
            if (ss != null && ss.y < (height / 2)) {
                var limit = ss.x - 4;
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
                title = title.substring(0, title.length() - 1);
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
