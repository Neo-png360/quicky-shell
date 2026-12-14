pragma Singleton

import QtQuick
import Quickshell

// Shared wall clock backed by Quickshell's native SystemClock.
// Ticks once per minute by default (60× fewer wakeups); switches to 1 s precision only
// when clockFormat includes seconds.
Singleton {
    id: root

    readonly property date now: clock.date
    readonly property bool _needSeconds: String(ConfigService.options.clockFormat ?? "").replace(/'[^']*'/g, "").indexOf("s") >= 0

    function format(fmt) {
        return Qt.formatDateTime(root.now, fmt);
    }

    SystemClock {
        id: clock
        precision: root._needSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
