import QtQuick
import Quickshell
import "../services"

// Hosts a DropdownPopup inside a LazyLoader so closed menus allocate ZERO PanelWindow,
// ZERO Wayland swapchain, ZERO GPU textures, and ZERO QML items until opened.
// Stays alive through the close animation, then unloads and schedules idle GC.
Scope {
    id: root

    property string menuName: ""
    property string screenName: ""
    property Component popup: null

    readonly property string menuId: menuName !== "" ? PopupService.makeId(menuName, screenName) : ""
    readonly property bool isOpen: PopupService.isOpen(menuId)
    property bool _alive: false

    function toggle() { PopupService.toggle(menuId); }
    function open() { PopupService.open(menuId); }
    function close() { PopupService.closeIf(menuId); }

    Component.onCompleted: if (root.isOpen) root._alive = true
    onIsOpenChanged: {
        if (root.isOpen) {
            unloadGuard.stop();
            root._alive = true;
        } else if (!loader.item || !loader.item.visible) {
            unloadGuard.stop();
            root._alive = false;
        } else {
            unloadGuard.restart();
        }
    }

    LazyLoader {
        id: loader
        active: root._alive
        component: root.popup
        onActiveChanged: if (!loader.active) PopupService.scheduleGc()
    }

    Connections {
        target: loader.item
        ignoreUnknownSignals: true
        function onClosed() {
            unloadGuard.stop();
            Qt.callLater(() => {
                if (root && !root.isOpen)
                    root._alive = false;
            });
        }
    }

    // Failsafe: guarantees the PanelWindow unloads even if a close animation is interrupted.
    Timer {
        id: unloadGuard
        interval: Theme.durFast + 180
        onTriggered: if (!root.isOpen) root._alive = false
    }
}
