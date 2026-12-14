import QtQuick
import "../services"
import "../components"

// Active window title on this monitor (empty square pill when no window is open).
IslandContainer {
    id: root

    readonly property string title: (MangoService.activeTitleForMonitor(root.screenName) ?? "").trim()
    readonly property bool hasTitle: root.title !== ""
    readonly property string startMenuId: PopupService.makeId("start", root.screenName)
    readonly property bool startOpen: PopupService.isOpen(root.startMenuId)

    square: !root.hasTitle

    PillBadge {
        square: !root.hasTitle
        text: root.title
        fill: root.startOpen ? Theme.accent : Theme.badgeFill
        maxTextWidth: ConfigService.options.windowTitleMaxWidth * Theme.fontScale
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                PopupService.toggle(root.startMenuId);
        }
    }
}
