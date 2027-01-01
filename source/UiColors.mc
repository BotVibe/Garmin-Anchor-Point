import Toybox.Graphics;
import Toybox.Lang;

//! Palette helpers so 1-bit MIP devices (Instinct Solar / E, etc.) stay readable.
//! Jungle annotations pick the mono vs color implementation per product.
//! Not (:glance): smoke builds exclude glance symbols; glance UI uses white directly.
module UiColors {

    (:colorDisplay)
    function isMonochrome() as Boolean {
        return false;
    }

    (:monoDisplay)
    function isMonochrome() as Boolean {
        return true;
    }

    function body(dim as Boolean) as Number {
        if (isMonochrome()) {
            return Graphics.COLOR_WHITE;
        }
        return dim ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_WHITE;
    }

    function title(dim as Boolean) as Number {
        if (isMonochrome()) {
            return Graphics.COLOR_WHITE;
        }
        return dim ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_WHITE;
    }

    function meta(dim as Boolean) as Number {
        if (isMonochrome()) {
            return Graphics.COLOR_WHITE;
        }
        return dim ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_LT_GRAY;
    }

    //! Body/meta text drawn on red alarm/outside/mute backgrounds.
    //! Orange/grey on red fails on 64-colour MIP (~1.5–2.8:1); force white.
    function onAlertBg(dim as Boolean) as Number {
        return Graphics.COLOR_WHITE;
    }

    function hint() as Number {
        return isMonochrome() ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY;
    }

    function accent() as Number {
        return isMonochrome() ? Graphics.COLOR_WHITE : Graphics.COLOR_BLUE;
    }

    function gps(qualityGood as Boolean, qualityPoor as Boolean) as Number {
        if (isMonochrome()) {
            return Graphics.COLOR_WHITE;
        }
        if (qualityGood) {
            return Graphics.COLOR_GREEN;
        }
        if (qualityPoor) {
            return Graphics.COLOR_YELLOW;
        }
        return Graphics.COLOR_ORANGE;
    }

    function statusOk(dim as Boolean) as Number {
        if (isMonochrome()) {
            return Graphics.COLOR_WHITE;
        }
        return dim ? Graphics.COLOR_DK_GREEN : Graphics.COLOR_GREEN;
    }

    function statusWarn(dim as Boolean) as Number {
        if (isMonochrome()) {
            return Graphics.COLOR_WHITE;
        }
        return dim ? Graphics.COLOR_ORANGE : Graphics.COLOR_YELLOW;
    }

    //! OUTSIDE / warn status on a red background — white for contrast.
    function statusWarnOnAlert(dim as Boolean) as Number {
        return Graphics.COLOR_WHITE;
    }

    //! NeedGps / accents on black: yellow stays readable.
    //! Mute chrome text on red should use onAlertBg() instead.
    function alert() as Number {
        return isMonochrome() ? Graphics.COLOR_WHITE : Graphics.COLOR_YELLOW;
    }

    //! Mute icon + countdown ring: yellow on colour (readable on black);
    //! white when drawn on red (caller may use onAlertBg for labels instead).
    function muteAccent() as Number {
        return isMonochrome() ? Graphics.COLOR_WHITE : Graphics.COLOR_YELLOW;
    }

    //! Ring/icon on red outside/mute screens — white beats yellow-on-red on 64c MIP.
    function muteAccentOnAlert() as Number {
        return Graphics.COLOR_WHITE;
    }

    function alarmBackground() as Number {
        return isMonochrome() ? Graphics.COLOR_BLACK : Graphics.COLOR_RED;
    }

    function outsideBackground(dim as Boolean) as Number {
        if (isMonochrome() || dim) {
            return Graphics.COLOR_BLACK;
        }
        return Graphics.COLOR_DK_RED;
    }
}
