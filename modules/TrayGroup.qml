import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "../menus"
import "tray"

// System tray island for background applications (StatusNotifierItem over DBus).
// Sits next to workspace tags and auto-hides cleanly when no tray apps are running.
// Shares ONE lazy TrayMenu popup so closed tray menus take zero RAM.
IslandContainer {
    id: root

    property var activeItem: null
    property Item activeAnchor: null

    shown: TrayService.hasItems
    spacing: Math.max(2, Math.round(Theme.badgeSpacing * 0.6))

    function toggleItemMenu(item, anchor) {
        if (!item || !item.hasMenu || !item.menu)
            return;
        if (trayMenu.isOpen && root.activeItem === item) {
            trayMenu.close();
            return;
        }
        root.activeItem = item;
        root.activeAnchor = anchor;
        trayMenu.open();
    }

    Connections {
        target: TrayService
        function onItemsChanged() {
            if (root.activeItem && !TrayService.contains(root.activeItem)) {
                trayMenu.close();
                root.activeItem = null;
                root.activeAnchor = null;
            }
        }
    }

    Repeater {
        model: TrayService.model

        delegate: TrayItemTile {
            id: tile
            required property var modelData
            item: tile.modelData
            menuOpen: trayMenu.isOpen && root.activeItem === tile.modelData
            Layout.alignment: Qt.AlignVCenter
            onMenuRequested: (trayItem, anchor) => root.toggleItemMenu(trayItem, anchor)
        }
    }

    LazyMenu {
        id: trayMenu
        menuName: "tray"
        screenName: root.screenName
        popup: Component {
            TrayMenu {
                menuName: trayMenu.menuName
                screenName: root.screenName
                trayItem: root.activeItem
                anchorItem: root.activeAnchor ?? root
                barWindow: root.barWindow
                topOffset: Theme.menuGap
                onClosed: {
                    if (!trayMenu.isOpen) {
                        root.activeItem = null;
                        root.activeAnchor = null;
                    }
                }
            }
        }
    }
}
