pragma Singleton

import QtQuick
import Quickshell

// Shared wall clock backed by Quickshell's native SystemClock.
// Ticks once per minute by default (60× fewer wakeups); switches to 1 s precision only
// when clockFormat shows seconds or CalendarMenu is open.
Singleton {
    id: root

    readonly property date now: clock.date
    property int _secondsUsers: 0
    readonly property bool _needSeconds: _secondsUsers > 0
        || String(ConfigService.options.clockFormat ?? "").indexOf("s") >= 0

    function setSecondsActive(on) {
        root._secondsUsers = Math.max(0, root._secondsUsers + (on ? 1 : -1));
    }

    function format(fmt) {
        return Qt.formatDateTime(root.now, fmt);
    }

    SystemClock {
        id: clock
        precision: root._needSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
