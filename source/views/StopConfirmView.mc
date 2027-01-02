import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Centered two-option stop confirm for round colour faces.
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

        var font = Graphics.FONT_TINY;
        var fontH = dc.getFontHeight(font);
        if (fontH < 16) {
            fontH = 16;
        }
        // Two rows + gap, vertically centred in the safe band.
        var gap = fontH + 10;
        var blockH = fontH + gap + fontH;
        var blockTop = m.top + ((m.height - blockH) / 2);
        if (blockTop < m.top) {
            blockTop = m.top;
        }
        var y0 = blockTop + (fontH / 2);
        var y1 = y0 + gap + fontH;

        drawRow(dc, m.cx, y0, endLabel, font, fontH, _selectedEnd);
        drawRow(dc, m.cx, y1, cancelLabel, font, fontH, !_selectedEnd);
    }

    private function drawRow(dc as Dc, cx as Number, y as Number, label as String, font as Graphics.FontDefinition, fontH as Number, selected as Boolean) as Void {
        if (selected) {
            var tw = dc.getTextWidthInPixels(label, font);
            var pad = 10;
            var h = fontH + 6;
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx - (tw / 2) - pad, y - (h / 2), tw + (2 * pad), h);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y, font, label, LayoutSafe.centerText());
    }
}
