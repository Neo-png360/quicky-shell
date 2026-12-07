pragma Singleton

import QtQuick
import Quickshell

// Tracks the single open dropdown across ALL bars/screens.
// Menu ids follow "<menuName>@<screenName>", e.g. "power@DP-1".
Singleton {
    id: root

    property string activeId: ""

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
}
