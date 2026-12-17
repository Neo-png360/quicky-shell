pragma Singleton

import QtQuick
import Quickshell

// Maps the ids used in config.json (layoutLeft/Center/Right, statusItems) to QML files.
// Register a new island or status badge here; nothing else needs to know about it.
Singleton {
    id: root

    // Bar islands, relative to modules/
    readonly property var islands: ({
        "settings": "SettingsButton.qml",
        "launcher": "LauncherButton.qml",
        "tags": "TagBar.qml",
        "tray": "TrayGroup.qml",
        "window": "ActiveWindow.qml",
        "spotify": "SpotifyWidget.qml",
        "monitor": "MonitorGroup.qml",
        "status": "SystemStatusGroup.qml",
        "powerProfile": "PowerProfileIsland.qml",
        "notifications": "NotificationButton.qml"
    })

    // Badges inside the Monitoring island (MonitorGroup), relative to modules/.
    readonly property var monitorBadges: ({
        "cpu": "status/CpuBadge.qml",
        "ram": "status/RamBadge.qml",
        "gpu": "status/GpuBadge.qml"
    })

    // Badges inside the System Status island (SystemStatusGroup), relative to modules/.
    // Key order = the order the Features tab re-inserts a badge that was switched off.
    readonly property var statusBadges: ({
        "clipboard": "status/ClipboardBadge.qml",
        "layout": "status/LayoutBadge.qml",
        "volume": "status/VolumeBadge.qml",
        "brightness": "status/BrightnessBadge.qml",
        "network": "status/NetworkBadge.qml",
        "bluetooth": "status/BluetoothBadge.qml",
        "battery": "status/BatteryBadge.qml",
        "clock": "status/ClockBadge.qml"
    })

    function islandUrl(id) {
        const file = islands[id];
        if (!file) {
            console.warn("[ModuleRegistry] unknown island id:", id);
            return "";
        }
        return Qt.resolvedUrl("../modules/" + file);
    }

    function monitorBadgeUrl(id) {
        const file = monitorBadges[id];
        if (!file) {
            console.warn("[ModuleRegistry] unknown monitor badge id:", id);
            return "";
        }
        return Qt.resolvedUrl("../modules/" + file);
    }

    function statusBadgeUrl(id) {
        const file = statusBadges[id];
        if (!file) {
            console.warn("[ModuleRegistry] unknown status badge id:", id);
            return "";
        }
        return Qt.resolvedUrl("../modules/" + file);
    }
}
