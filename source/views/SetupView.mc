import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

//! Initial screen: GPS status, radius, set anchor & start.
class SetupView extends WatchUi.View {

    private var _monitor as AnchorMonitor;

    public function initialize(monitor as AnchorMonitor) {
        View.initialize();
        _monitor = monitor;
    }

    public function onUpdate(dc as Dc) as Void {
        var m = LayoutSafe.forDc(dc);
        var showNeed = _monitor.shouldShowNeedGps();
        // Compact Instinct: drop title so UP/DOWN + GPS:set fit under the
        // subscreen; Keep-open stays colour-watch only.
        // Small colour rounds (≤240): keep title, drop Keep-open (footer chord).
        var showTitle = !m.compact;
        var showKeep = !m.compact && !m.smallRound;
        var showRadiusHint = true;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var titleFont = Graphics.FONT_SMALL;
        var radiusFont = m.compact ? Graphics.FONT_TINY : Graphics.FONT_MEDIUM;
        if (m.smallRound && !m.compact) {
            radiusFont = Graphics.FONT_SMALL;
        }
        // FONT_TINY is ~15–18px tall on Instinct — step must clear glyph boxes.
        // NeedGps adds a fifth compact line; tighten slightly so the start hint fits.
        // Small colour rounds pack from the top; step must clear FONT_SMALL title/radius
        // (an 18px step overlapped GPS / Radius on 218–240px faces).
        var packTop = m.compact || m.smallRound;
        var step = (m.compact && showNeed) ? 16 : 18;
        if (m.smallRound) {
            var titleH = dc.getFontHeight(titleFont);
            var radiusH = dc.getFontHeight(radiusFont);
            var gpsH = dc.getFontHeight(Graphics.FONT_TINY);
            step = titleH;
            if (radiusH > step) {
                step = radiusH;
            }
            if (gpsH > step) {
                step = gpsH;
            }
            step += 2;
        }

        var fonts = [] as Array;
        if (showTitle) {
            fonts.add(titleFont);
        }
        fonts.add(Graphics.FONT_TINY); // gps
        if (showNeed) {
            fonts.add(Graphics.FONT_XTINY);
        }
        fonts.add(radiusFont);
        if (showRadiusHint) {
            fonts.add(Graphics.FONT_XTINY);
        }
        fonts.add(Graphics.FONT_XTINY); // set anchor
        if (showKeep) {
            fonts.add(Graphics.FONT_XTINY);
        }

        var i = 0;
        var y = 0;
        var justify = packTop ? Graphics.TEXT_JUSTIFY_CENTER : LayoutSafe.centerText();

        if (showTitle) {
            y = packTop ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(m.cx, y, titleFont, WatchUi.loadResource(Rez.Strings.TitleSetup) as String, justify);
            i++;
        }

        var accuracy = _monitor.getAccuracy();
        var gpsText = WatchUi.loadResource(Geo.qualityStringId(accuracy)) as String;
        y = packTop ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.setColor(UiColors.gps(Geo.isFixGood(accuracy), accuracy == Position.QUALITY_POOR), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m.cx, y, Graphics.FONT_TINY, gpsText, justify);
        i++;

        if (showNeed) {
            y = packTop ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
            dc.setColor(UiColors.alert(), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m.cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.NeedGps) as String, justify);
            i++;
        }

        y = packTop ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.setColor(UiColors.accent(), Graphics.COLOR_TRANSPARENT);
        var radiusLine = (WatchUi.loadResource(Rez.Strings.RadiusLabel) as String) + ": " + _monitor.getRadiusMeters().toString() + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        dc.drawText(m.cx, y, radiusFont, radiusLine, justify);
        i++;

        dc.setColor(UiColors.hint(), Graphics.COLOR_TRANSPARENT);
        if (showRadiusHint) {
            y = packTop ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
            dc.drawText(m.cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintChangeRadius) as String, justify);
            i++;
        }

        y = packTop ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.drawText(m.cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintSetAnchor) as String, justify);
        i++;

        if (showKeep) {
            var keepText = WatchUi.loadResource(Rez.Strings.HintKeepOpen) as String;
            y = m.fitCenteredY(dc, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_XTINY, keepText);
            dc.drawText(m.cx, y, Graphics.FONT_XTINY, keepText, LayoutSafe.centerText());
        }
    }
}
