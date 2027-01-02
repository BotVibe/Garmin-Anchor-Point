import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Live monitoring screen.
class MonitorView extends WatchUi.View {

    private var _monitor as AnchorMonitor;

    public function initialize(monitor as AnchorMonitor) {
        View.initialize();
        _monitor = monitor;
    }

    public function onUpdate(dc as Dc) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var m = LayoutSafe.forDc(dc);
        var cx = m.cx;
        var cy = m.top + (m.height / 2);

        if (_monitor.isDisplayOff()) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            return;
        }

        var dim = _monitor.isDisplayDim();
        var outside = _monitor.isOutside();
        var muted = _monitor.isAlarmMuted();

        var bg = outside ? UiColors.outsideBackground(dim) : Graphics.COLOR_BLACK;
        dc.setColor(bg, bg);
        dc.clear();

        if (muted) {
            drawMutedScreen(dc, m, cx, cy, width, height, dim, outside);
            return;
        }

        // Compact / smallRound: status + dist + radius + menu (drop title/runtime/GPS).
        // Pack from the top on both — even lineY still pushes footers into the chord.
        var dense = m.compact || m.smallRound;
        var step = m.smallRound ? 20 : 18;
        var i = 0;
        var y = 0;
        var justify = dense ? Graphics.TEXT_JUSTIFY_CENTER : LayoutSafe.centerText();

        var statusFont = dense ? Graphics.FONT_SMALL : Graphics.FONT_MEDIUM;
        var distFont = m.compact ? Graphics.FONT_XTINY : (m.smallRound ? Graphics.FONT_TINY : Graphics.FONT_SMALL);
        var radiusFont = m.compact ? Graphics.FONT_XTINY : Graphics.FONT_TINY;

        var fonts = [] as Array;
        if (!dense) {
            fonts.add(Graphics.FONT_TINY); // title
        }
        fonts.add(statusFont);
        fonts.add(distFont);
        fonts.add(radiusFont);
        if (!dense) {
            fonts.add(Graphics.FONT_XTINY); // gps
            fonts.add(Graphics.FONT_XTINY); // runtime
        }
        fonts.add(Graphics.FONT_XTINY); // menu

        if (!dense) {
            dc.setColor(UiColors.title(dim), Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_TINY, WatchUi.loadResource(Rez.Strings.TitleMonitor) as String, LayoutSafe.centerText());
            i++;
        }

        // White OUTSIDE on red; green INSIDE on black.
        var statusColor = outside ? UiColors.statusWarnOnAlert(dim) : UiColors.statusOk(dim);
        var statusText = outside
            ? (WatchUi.loadResource(Rez.Strings.StatusWarn) as String)
            : (WatchUi.loadResource(Rez.Strings.StatusOk) as String);
        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, statusFont, statusText, justify);
        i++;

        var dist = _monitor.getDistanceMeters();
        var distText = (WatchUi.loadResource(Rez.Strings.DistanceLabel) as String) + ": " + dist.format("%.0f") + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.setColor(outside ? UiColors.onAlertBg(dim) : UiColors.body(dim), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, distFont, distText, justify);
        i++;

        var metaColor = outside ? UiColors.onAlertBg(dim) : UiColors.meta(dim);
        var radiusText = (WatchUi.loadResource(Rez.Strings.RadiusLabel) as String) + ": " + _monitor.getRadiusMeters().toString() + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.setColor(metaColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, radiusFont, radiusText, justify);
        i++;

        if (!dense) {
            var gpsText = WatchUi.loadResource(Geo.qualityStringId(_monitor.getAccuracy())) as String;
            dc.drawText(cx, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_XTINY, gpsText, LayoutSafe.centerText());
            i++;

            var elapsed = formatElapsed(_monitor.getElapsedSeconds());
            var runtimeText = (WatchUi.loadResource(Rez.Strings.RuntimeLabel) as String) + ": " + elapsed;
            dc.drawText(cx, m.lineCenterY(dc, fonts, i, 4), Graphics.FONT_XTINY, runtimeText, LayoutSafe.centerText());
            i++;
        }

        y = dense ? m.stackY(i, step) : m.lineCenterY(dc, fonts, i, 4);
        dc.setColor(metaColor, Graphics.COLOR_TRANSPARENT);
        var menuHint = WatchUi.loadResource(Rez.Strings.HintMonitorMenu) as String;
        if (dense) {
            y = m.fitTopY(dc, y, Graphics.FONT_XTINY, menuHint);
            dc.drawText(cx, y, Graphics.FONT_XTINY, menuHint, Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            y = m.fitCenteredY(dc, y, Graphics.FONT_XTINY, menuHint);
            dc.drawText(cx, y, Graphics.FONT_XTINY, menuHint, LayoutSafe.centerText());
        }
    }

    private function drawMutedScreen(dc as Dc, m as LayoutSafe.Metrics, cx as Number, cy as Number, width as Number, height as Number, dim as Boolean, outside as Boolean) as Void {
        var statusColor = outside ? UiColors.statusWarnOnAlert(dim) : UiColors.statusOk(dim);
        var statusText = outside
            ? (WatchUi.loadResource(Rez.Strings.StatusWarn) as String)
            : (WatchUi.loadResource(Rez.Strings.StatusOk) as String);
        if (m.compact) {
            // Compact: icon + paused countdown only. Use full-width center —
            // content is below the subscreen so the left-of-circle cx clips.
            var muteCx = width / 2;
            var iconCy = m.top + (m.height / 2) - 4;
            drawMuteRing(dc, muteCx, iconCy, m);
            drawMutedSpeakerIcon(dc, muteCx, iconCy);
            var remain = _monitor.getAlarmMuteRemainingSeconds();
            var mutedText = (WatchUi.loadResource(Rez.Strings.HintAlarmMuted) as String) + " " + remain.toString() + (WatchUi.loadResource(Rez.Strings.SecondsUnit) as String);
            dc.setColor(UiColors.onAlertBg(dim), Graphics.COLOR_TRANSPARENT);
            dc.drawText(muteCx, m.top + m.height - 14, Graphics.FONT_XTINY, mutedText, Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        var labelFont = Graphics.FONT_XTINY;
        var labelH = dc.getFontHeight(labelFont);
        if (labelH < 14) {
            labelH = 14;
        }
        var labelStep = labelH + 8;
        var ringR = muteRingRadius(m);
        var statusH = dc.getFontHeight(Graphics.FONT_TINY);
        if (statusH < 14) {
            statusH = 14;
        }

        // Centre the status + ring + paused/Distance block in the safe band.
        var ringBlock = (ringR * 2) + 12;
        var labelsBlock = labelStep + labelH;
        var blockH = statusH + 8 + ringBlock + 6 + labelsBlock;
        var blockTop = m.top + ((m.height - blockH) / 2);
        if (blockTop < m.top) {
            blockTop = m.top;
        }

        dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, blockTop + (statusH / 2), Graphics.FONT_TINY, statusText, LayoutSafe.centerText());

        var iconCy = blockTop + statusH + 8 + ringR + 6;
        drawMuteRing(dc, cx, iconCy, m);
        drawMutedSpeakerIcon(dc, cx, iconCy);

        var remain = _monitor.getAlarmMuteRemainingSeconds();
        var mutedText = (WatchUi.loadResource(Rez.Strings.HintAlarmMuted) as String) + " " + remain.toString() + (WatchUi.loadResource(Rez.Strings.SecondsUnit) as String);
        var labelY = iconCy + ringR + 6 + (labelH / 2);
        var bandBottom = m.top + m.height;
        if (labelY + labelStep + (labelH / 2) > bandBottom) {
            labelY = bandBottom - labelStep - (labelH / 2);
        }
        dc.setColor(UiColors.onAlertBg(dim), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, labelY, labelFont, mutedText, LayoutSafe.centerText());

        var dist = _monitor.getDistanceMeters();
        var distText = (WatchUi.loadResource(Rez.Strings.DistanceLabel) as String) + ": " + dist.format("%.0f") + " " + (WatchUi.loadResource(Rez.Strings.MetersUnit) as String);
        dc.setColor(UiColors.onAlertBg(dim), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, labelY + labelStep, labelFont, distText, LayoutSafe.centerText());
    }

    private function muteRingRadius(m as LayoutSafe.Metrics) as Number {
        // Icon-sized ring — never fill the content band (that crossed muted text).
        var radius = 32;
        if (m.compact) {
            radius = 22;
        } else if (m.smallRound) {
            radius = (m.width <= 200) ? 20 : 24;
        }
        if (radius < 10) {
            radius = 10;
        }
        return radius;
    }

    private function drawMuteRing(dc as Dc, cx as Number, cy as Number, m as LayoutSafe.Metrics) as Void {
        var remaining = _monitor.getAlarmMuteRemainingSeconds();
        var total = _monitor.getAlarmMuteTotalSeconds();
        if ((total <= 0) || (remaining <= 0)) {
            return;
        }

        var radius = muteRingRadius(m);

        var fraction = (remaining * 1.0) / total;
        var sweep = (fraction * 360.0).toNumber();
        if (sweep < 1) {
            return;
        }

        dc.setColor(UiColors.muteAccentOnAlert(), Graphics.COLOR_TRANSPARENT);
        if (dc has :setPenWidth) {
            dc.setPenWidth(3);
        }

        var startDeg = 90 + ((1.0 - fraction) * 360.0).toNumber();
        dc.drawArc(cx, cy, radius, Graphics.ARC_COUNTER_CLOCKWISE, startDeg, startDeg + sweep);
    }

    private function drawMutedSpeakerIcon(dc as Dc, cx as Number, cy as Number) as Void {
        dc.setColor(UiColors.muteAccentOnAlert(), Graphics.COLOR_TRANSPARENT);
        if (dc has :setPenWidth) {
            dc.setPenWidth(2);
        }

        var bodyLeft = cx - 14;
        var bodyTop = cy - 6;
        dc.fillRectangle(bodyLeft, bodyTop, 8, 12);

        var coneLeft = bodyLeft + 8;
        dc.drawLine(coneLeft, bodyTop, cx + 8, cy - 14);
        dc.drawLine(cx + 8, cy - 14, cx + 8, cy + 14);
        dc.drawLine(cx + 8, cy + 14, coneLeft, bodyTop + 12);
        dc.drawLine(coneLeft, bodyTop, coneLeft, bodyTop + 12);

        if (dc has :setPenWidth) {
            dc.setPenWidth(3);
        }
        dc.drawLine(cx - 18, cy + 14, cx + 14, cy - 14);
    }

    private function formatElapsed(totalSeconds as Number) as String {
        var hours = totalSeconds / 3600;
        var minutes = (totalSeconds % 3600) / 60;
        var seconds = totalSeconds % 60;
        if (hours > 0) {
            return hours.toString() + ":" + pad2(minutes) + ":" + pad2(seconds);
        }
        return minutes.toString() + ":" + pad2(seconds);
    }

    private function pad2(value as Number) as String {
        if (value < 10) {
            return "0" + value.toString();
        }
        return value.toString();
    }
}
