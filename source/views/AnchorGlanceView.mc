import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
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
        var width = dc.getWidth();
        var height = dc.getHeight();
        var x = 2;
        var maxW = textMaxWidth(width);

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
        // truncation ("Anchor Poin") when the glance strip is narrow (venu3).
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
        dc.drawText(x, height * 8 / 100, titleFont, title, Graphics.TEXT_JUSTIFY_LEFT);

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
