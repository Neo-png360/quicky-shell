import QtQuick
import Quickshell
import "../services"
import "../components"
import "../osd"

// Active window title on this monitor (empty square pill when no window is open) + lazy OSD host.
IslandContainer {
    id: root

    readonly property string title: (MangoService.activeTitleForMonitor(root.screenName) ?? "").trim()
    readonly property bool hasTitle: root.title !== ""
    readonly property bool osdWanted: OsdService.active && OsdService.screenName === root.screenName && root.visible
    property bool _osdAlive: false

    square: !root.hasTitle

    onOsdWantedChanged: {
        if (root.osdWanted)
            root._osdAlive = true;
        else if (!osdLoader.item || !osdLoader.item.visible)
            root._osdAlive = false;
    }

    PillBadge {
        interactive: false
        square: !root.hasTitle
        text: root.title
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
