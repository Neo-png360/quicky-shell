pragma Singleton

import QtQuick
import Quickshell

// Shared wall clock, ticking once per second.
Singleton {
    id: root

    property date now: new Date()

    function format(fmt) {
        return Qt.formatDateTime(root.now, fmt);
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
}
