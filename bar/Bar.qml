import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "../modules/status"
import "../menus"
import "../osd"

// One transparent bar window per screen; only islands draw, and menus/OSD use separate overlay windows.
PanelWindow {
    id: bar

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool hasClipboardWidget: ConfigService.statusBadgeShown("clipboard")
    readonly property bool hasLauncherWidget: ConfigService.hasIsland("launcher")
    readonly property bool hasNotificationsWidget: ConfigService.hasIsland("notifications")
    readonly property bool hasStatusIsland: ConfigService.hasIsland("status")
    readonly property bool osdWanted: OsdService.active && OsdService.screenName === bar.screenName
    property bool _osdAlive: false

    Component.onCompleted: if (bar.osdWanted) bar._osdAlive = true
    onOsdWantedChanged: {
        if (bar.osdWanted) {
            osdUnloadGuard.stop();
            bar._osdAlive = true;
        } else if (!osdLoader.item || !osdLoader.item.visible) {
            osdUnloadGuard.stop();
            bar._osdAlive = false;
        } else {
            osdUnloadGuard.restart();
        }
    }

    screen: modelData
    color: "transparent"
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barOuterHeight
    exclusiveZone: Theme.barOuterHeight

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    Item {
        id: content
        anchors.fill: parent
        anchors.margins: Theme.edgeMargin

        BarSection {
            id: leftSection
            anchors.left: parent.left; anchors.top: parent.top
            moduleIds: ConfigService.options.layoutLeft
            screenName: bar.screenName; barWindow: bar
        }

        BarSection {
            id: centerSection
            anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top
            moduleIds: ConfigService.options.layoutCenter
            screenName: bar.screenName; barWindow: bar
        }

        Row {
            anchors.right: parent.right; anchors.top: parent.top
            height: Theme.barHeight
            spacing: Theme.islandSpacing

            IslandContainer {
                visible: !bar.hasStatusIsland && UsbService.hasUsb
                square: true
                screenName: bar.screenName; barWindow: bar
                UsbBadge { screenName: bar.screenName; barWindow: bar }
            }

            BarSection {
                id: rightSection
                moduleIds: ConfigService.options.layoutRight
                screenName: bar.screenName; barWindow: bar
            }
        }
    }

    LazyLoader {
        id: osdLoader
        active: bar._osdAlive
        onActiveChanged: if (!osdLoader.active) PopupService.scheduleGc()

        LevelOsd {
            anchorItem: centerSection.width > 0 ? centerSection : null
            barWindow: bar
            screenName: bar.screenName
            onClosed: {
                osdUnloadGuard.stop();
                Qt.callLater(() => { if (bar && !bar.osdWanted) bar._osdAlive = false; });
            }
        }
    }

    Timer {
        id: osdUnloadGuard
        interval: Theme.durFast + 180
        onTriggered: if (!bar.osdWanted) bar._osdAlive = false
    }

    LazyMenu {
        menuName: "start"
        screenName: bar.screenName
        popup: Component { StartMenu { menuName: "start"; screenName: bar.screenName; barWindow: bar } }
    }

    LazyMenu {
        menuName: "powerOverlay"
        screenName: bar.screenName
        popup: Component { PowerOverlay { menuName: "powerOverlay"; screenName: bar.screenName; barWindow: bar } }
    }

    LazyMenu {
        id: fallbackLauncher
        menuName: bar.hasLauncherWidget ? "" : "launcher"
        screenName: bar.screenName
        popup: Component { LauncherMenu { menuName: fallbackLauncher.menuName; screenName: bar.screenName; barWindow: bar } }
    }

    LazyMenu {
        id: fallbackClipboard
        menuName: bar.hasClipboardWidget ? "" : "clipboard"
        screenName: bar.screenName
        popup: Component {
            ClipboardMenu {
                menuName: fallbackClipboard.menuName
                screenName: bar.screenName; barWindow: bar
                panelWidth: Math.round(460 * Theme.fontScale)
                centered: true; dim: true
            }
        }
    }

    LazyMenu {
        id: fallbackNotifications
        menuName: bar.hasNotificationsWidget ? "" : "notifications"
        screenName: bar.screenName
        popup: Component {
            NotificationMenu {
                menuName: fallbackNotifications.menuName
                screenName: bar.screenName; barWindow: bar
                centerX: true
            }
        }
    }

    LazyLoader {
        active: PopupService.hasOpen && PopupService.activeScreen !== "" && PopupService.activeScreen !== bar.screenName
        onActiveChanged: if (!active) PopupService.scheduleGc()

        ScreenClickCatcher {
            targetScreen: bar.modelData
            screenName: bar.screenName
        }
    }
}
