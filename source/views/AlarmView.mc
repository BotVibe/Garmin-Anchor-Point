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
        // Compact / small colour: ALARM, dist, ack, menu (drop body / radius / UP/DOWN).
        // Pack from the top on dense faces so MENU stays above the round chord.
        var dense = m.compact || m.smallRound;
        var step = m.smallRound ? 20 : 18;
        var i = 0;
        var y = 0;
        var justify = dense ? Graphics.TEXT_JUSTIFY_CENTER : LayoutSafe.centerText();

        var titleFont = dense ? Graphics.FONT_TINY : Graphics.FONT_MEDIUM;
        var distFont = m.compact ? Graphics.FONT_XTINY : (m.smallRound ? Graphics.FONT_TINY : Graphics.FONT_SMALL);

        var fonts = [] as Array;
        fonts.add(titleFont);
        if (!dense) {
            fonts.add(Graphics.FONT_TINY); // body
        }
        fonts.add(distFont);
        if (!dense) {
            fonts.add(Graphics.FONT_XTINY); // radius
        }
        fonts.add(Graphics.FONT_XTINY); // ack
        if (!dense) {
            fonts.add(Graphics.FONT_XTINY); // radius hint
        }
        fonts.add(Graphics.FONT_XTINY); // menu

        var bg = UiColors.alarmBackground();
        dc.setColor(bg, bg);
        dc.clear();

        // Alarm chrome is always white on red (or white on black mono).
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.drawText(m.cx, y, titleFont, WatchUi.loadResource(Rez.Strings.TitleAlarm) as String, justify);
        i++;

        if (!dense) {
            dc.drawText(m.cx, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_TINY, WatchUi.loadResource(Rez.Strings.AlarmBody) as String, LayoutSafe.centerText());
            i++;
        }

        var dist = _monitor.getDistanceMeters();
        var distText = (WatchUi.loadResource(Rez.Strings.DistanceLabel) as String) + ": " + dist.format("%.0f") + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.drawText(m.cx, y, distFont, distText, justify);
        i++;

        if (!dense) {
            var radiusText = (WatchUi.loadResource(Rez.Strings.RadiusLabel) as String) + ": " + _monitor.getRadiusMeters().toString() + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
            dc.drawText(m.cx, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_XTINY, radiusText, LayoutSafe.centerText());
            i++;
        }

        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.drawText(m.cx, y, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintAlarmAck) as String, justify);
        i++;

        if (!dense) {
            dc.drawText(m.cx, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.HintAlarmRadius) as String, LayoutSafe.centerText());
            i++;
        }

        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        var menuHint = WatchUi.loadResource(Rez.Strings.HintAlarmMenu) as String;
        if (dense) {
            y = m.fitTopY(dc, y, Graphics.FONT_XTINY, menuHint);
            dc.drawText(m.cx, y, Graphics.FONT_XTINY, menuHint, Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            y = m.fitCenteredY(dc, y, Graphics.FONT_XTINY, menuHint);
            dc.drawText(m.cx, y, Graphics.FONT_XTINY, menuHint, LayoutSafe.centerText());
        }
    }
}
