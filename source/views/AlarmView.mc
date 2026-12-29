import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Full-screen alarm while the boat is outside the radius.
class AlarmView extends WatchUi.View {

    private var _monitor as AnchorMonitor;

    public function initialize(monitor as AnchorMonitor) {
        View.initialize();
        _monitor = monitor;
    }

    public function onHide() as Void {
        _monitor.onAlarmViewClosed();
    }

    public function onUpdate(dc as Dc) as Void {
        var m = LayoutSafe.forDc(dc);
        // Compact: ALARM, dist, GPS ack, menu (drop body / radius / UP/DOWN).
        var step = 18;
        var i = 0;
        var y = 0;
        var lines = m.compact ? 4 : 7;

        var bg = UiColors.alarmBackground();
        dc.setColor(bg, bg);
        dc.clear();

        y = m.compact ? m.stackY(i, step) : m.lineY(i, lines, 2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var titleFont = m.compact ? Graphics.FONT_TINY : Graphics.FONT_MEDIUM;
        dc.drawText(m.cx, y, titleFont, WatchUi.loadResource(Rez.Strings.TitleAlarm) as String, Graphics.TEXT_JUSTIFY_CENTER);
        i++;

        if (!m.compact) {
            dc.drawText(m.cx, m.lineY(i, lines, 2), Graphics.FONT_TINY, WatchUi.loadResource(Rez.Strings.AlarmBody) as String, Graphics.TEXT_JUSTIFY_CENTER);
            i++;
        }

        var dist = _monitor.getDistanceMeters();
        var distText = (WatchUi.loadResource(Rez.Strings.DistanceLabel) as String) + ": " + dist.format("%.0f") + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        y = m.compact ? m.stackY(i, step) : m.lineY(i, lines, 2);
        var distFont = m.compact ? Graphics.FONT_XTINY : Graphics.FONT_SMALL;
        dc.drawText(m.cx, y, distFont, distText, Graphics.TEXT_JUSTIFY_CENTER);
        i++;

        if (!m.compact) {
            var radiusText = (WatchUi.loadResource(Rez.Strings.RadiusLabel) as String) + ": " + _monitor.getRadiusMeters().toString() + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
            dc.drawText(m.cx, m.lineY(i, lines, 2), Graphics.FONT_XTINY, radiusText, Graphics.TEXT_JUSTIFY_CENTER);
            i++;
        }

        y = m.compact ? m.stackY(i, step) : m.lineY(i, lines, 2);
        dc.drawText(m.cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintAlarmAck) as String, Graphics.TEXT_JUSTIFY_CENTER);
        i++;

        if (!m.compact) {
            dc.drawText(m.cx, m.lineY(i, lines, 2), Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintAlarmRadius) as String, Graphics.TEXT_JUSTIFY_CENTER);
            i++;
        }

        y = m.compact ? m.stackY(i, step) : m.lineY(i, lines, 2);
        dc.drawText(m.cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintAlarmMenu) as String, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
