import QtQuick
import Quickshell
import "../services"
import "../components"
import "../osd"

// Title of the focused client on THIS bar's monitor (placeholder when nothing is focused).
// Also hosts the volume / brightness meter lazily underneath it (osd/LevelOsd.qml).
IslandContainer {
    id: root

    readonly property string title: MangoService.activeTitleForMonitor(root.screenName) ?? ""
    readonly property bool osdWanted: OsdService.active && OsdService.screenName === root.screenName && root.visible
    property bool _osdAlive: false

    onOsdWantedChanged: {
        if (root.osdWanted)
            root._osdAlive = true;
        else if (!osdLoader.item || !osdLoader.item.visible)
            root._osdAlive = false;
    }

    PillBadge {
        interactive: false
        text: root.title !== "" ? root.title : ConfigService.options.windowPlaceholder
        maxTextWidth: ConfigService.options.windowTitleMaxWidth * Theme.fontScale
    }

    LazyLoader {
        id: osdLoader
        active: root._osdAlive
        onActiveChanged: if (!osdLoader.active) PopupService.scheduleGc()

        LevelOsd {
            anchorItem: root
            barWindow: root.barWindow
            screenName: root.screenName
            onClosed: Qt.callLater(() => {
                if (root && !root.osdWanted)
                    root._osdAlive = false;
            })
        }
    }
}
