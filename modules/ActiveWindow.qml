import QtQuick
import "../services"
import "../components"
import "../osd"

// Title of the focused client on THIS bar's monitor (placeholder when nothing is focused).
// Also hosts the volume / brightness meter that appears underneath it (osd/LevelOsd.qml).
IslandContainer {
    id: root

    readonly property string title: MangoService.activeTitleForMonitor(root.screenName) ?? ""

    PillBadge {
        interactive: false
        text: root.title !== "" ? root.title : ConfigService.options.windowPlaceholder
        maxTextWidth: ConfigService.options.windowTitleMaxWidth * Theme.fontScale
    }

    LevelOsd {
        anchorItem: root
        barWindow: root.barWindow
        screenName: root.screenName
    }
}
