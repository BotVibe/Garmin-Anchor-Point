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
        var width = dc.getWidth();
        var height = dc.getHeight();
        var cx = width / 2;
        var showNeed = _monitor.shouldShowNeedGps();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, height * 6 / 100, Graphics.FONT_SMALL, WatchUi.loadResource(Rez.Strings.TitleSetup) as String, Graphics.TEXT_JUSTIFY_CENTER);

        var accuracy = _monitor.getAccuracy();
        var gpsText = WatchUi.loadResource(Geo.qualityStringId(accuracy)) as String;
        dc.setColor(UiColors.gps(Geo.isFixGood(accuracy), accuracy == Position.QUALITY_POOR), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, height * 18 / 100, Graphics.FONT_TINY, gpsText, Graphics.TEXT_JUSTIFY_CENTER);

        var radiusY = height * 32 / 100;
        var hintY0 = height * 50 / 100;
        if (showNeed) {
            dc.setColor(UiColors.alert(), Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, height * 28 / 100, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.NeedGps) as String, Graphics.TEXT_JUSTIFY_CENTER);
            radiusY = height * 38 / 100;
            hintY0 = height * 54 / 100;
        }

        dc.setColor(UiColors.accent(), Graphics.COLOR_TRANSPARENT);
        var radiusLine = (WatchUi.loadResource(Rez.Strings.RadiusLabel) as String) + ": " + _monitor.getRadiusMeters().toString() + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        dc.drawText(cx, radiusY, Graphics.FONT_MEDIUM, radiusLine, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(UiColors.hint(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, hintY0, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintChangeRadius) as String, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, hintY0 + height * 8 / 100, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintSetAnchor) as String, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, hintY0 + height * 16 / 100, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintKeepOpen) as String, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
