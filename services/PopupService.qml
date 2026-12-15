pragma Singleton

import QtQuick
import Quickshell

// Tracks the single open dropdown across ALL bars/screens.
// Menu ids follow "<menuName>@<screenName>", e.g. "power@DP-1".
Singleton {
    id: root

    property string activeId: ""
    property int settingsTab: 0           // remembered across lazy SettingsMenu unload/reload
    readonly property bool hasOpen: activeId !== ""
    readonly property string activeScreen: {
        const at = activeId.indexOf("@");
        return at >= 0 ? activeId.slice(at + 1) : "";
    }

    function makeId(menuName, screenName) {
        return menuName + "@" + screenName;
    }

    function isOpen(id) {
        return id !== "" && activeId === id;
    }

    function open(id) {
        activeId = id;
    }

    function toggle(id) {
        activeId = (activeId === id) ? "" : id;
    }

    function close() {
        activeId = "";
    }

    // Close only if `id` is the open one.
    function closeIf(id) {
        if (activeId === id)
            activeId = "";
    }

    // Reclaim destroyed QML/JS objects shortly after a lazy popup unloads (never while one is open).
    function scheduleGc() {
        gcTimer.restart();
    }

    function _runGc() {
        if (root.activeId === "" && typeof gc === "function")
            gc();
    }

    Timer {
        id: gcTimer
        interval: 300
        onTriggered: root._runGc()
    }

    // Gentle periodic sweep when idle so QV4 JS heap never drifts upward over multi-hour sessions.
    Timer {
        interval: 300000
        repeat: true
        running: true
        onTriggered: root._runGc()
    }
}
