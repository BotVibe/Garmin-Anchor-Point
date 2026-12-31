import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Centered two-option stop confirm for ≤240 round colour faces.
//! Menu2 left-aligns rows into the round chord and clips Continue.
class StopConfirmView extends WatchUi.View {

    private var _selectedEnd as Boolean;

    public function initialize(selectedEnd as Boolean) {
        View.initialize();
        _selectedEnd = selectedEnd;
    }

    public function setSelectedEnd(selectedEnd as Boolean) as Void {
        _selectedEnd = selectedEnd;
    }

    public function onUpdate(dc as Dc) as Void {
        var m = LayoutSafe.forDc(dc);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var endLabel = WatchUi.loadResource(Rez.Strings.MenuEnd) as String;
        var cancelLabel = WatchUi.loadResource(Rez.Strings.MenuCancel) as String;

        // Two centered rows well clear of the round chord.
        var y0 = m.top + (m.height * 28) / 100;
        var y1 = m.top + (m.height * 55) / 100;
        var font = Graphics.FONT_SMALL;

        drawRow(dc, m.cx, y0, endLabel, font, _selectedEnd);
        drawRow(dc, m.cx, y1, cancelLabel, font, !_selectedEnd);
    }

    private function drawRow(dc as Dc, cx as Number, y as Number, label as String, font as Graphics.FontDefinition, selected as Boolean) as Void {
        if (selected) {
            var tw = dc.getTextWidthInPixels(label, font);
            var pad = 10;
            var h = 22;
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx - (tw / 2) - pad, y - 2, tw + (2 * pad), h);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, font, label, Graphics.TEXT_JUSTIFY_CENTER);
    }
}
