import Toybox.Lang;
import Toybox.WatchUi;

//! Input for StopConfirmView (≤240 colour rounds).
class StopConfirmDelegate extends WatchUi.BehaviorDelegate {

    private var _monitor as AnchorMonitor;
    private var _view as StopConfirmView;
    private var _selectedEnd as Boolean;

    public function initialize(monitor as AnchorMonitor, view as StopConfirmView, selectedEnd as Boolean) {
        BehaviorDelegate.initialize();
        _monitor = monitor;
        _view = view;
        _selectedEnd = selectedEnd;
    }

    private function setSelection(selectedEnd as Boolean) as Void {
        _selectedEnd = selectedEnd;
        _view.setSelectedEnd(selectedEnd);
        WatchUi.requestUpdate();
    }

    private function confirm() as Boolean {
        if (_selectedEnd) {
            var popAlarm = _monitor.isAlarmViewPushed();
            _monitor.stopMonitoring();
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
            if (popAlarm) {
                WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
            }
            WatchUi.switchToView(new $.SetupView(_monitor), new $.SetupDelegate(_monitor), WatchUi.SLIDE_RIGHT);
        } else {
            _monitor.resetDisplayIdle();
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }
        return true;
    }

    public function onSelect() as Boolean {
        return confirm();
    }

    public function onBack() as Boolean {
        _monitor.resetDisplayIdle();
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    public function onNextPage() as Boolean {
        setSelection(!_selectedEnd);
        return true;
    }

    public function onPreviousPage() as Boolean {
        setSelection(!_selectedEnd);
        return true;
    }

    public function onKey(evt as KeyEvent) as Boolean {
        var key = evt.getKey();
        if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            return confirm();
        }
        if (key == WatchUi.KEY_ESC || key == WatchUi.KEY_LAP) {
            _monitor.resetDisplayIdle();
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            return true;
        }
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            setSelection(!_selectedEnd);
            return true;
        }
        return false;
    }
}
