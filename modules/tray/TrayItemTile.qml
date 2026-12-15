import QtQuick
import Quickshell.Widgets
import "../../services"

// Single background-app icon inside the System Tray island.
// Left click activates the app (or opens its menu if `onlyMenu`), right click opens the
// themed DBus menu, middle click triggers secondary action, and scroll forwards wheel deltas.
Rectangle {
    id: tile

    required property var item
    property bool menuOpen: false

    readonly property bool hovered: mouse.containsMouse
    readonly property bool pressed: mouse.pressed
    readonly property real iconPx: Math.max(14, Math.round(Theme.badgeHeight * 0.72))
    readonly property bool iconMissing: !tile.item || String(tile.item.icon ?? "") === ""
                                        || appIcon.status === Image.Error
    readonly property string fallbackGlyph: {
        const label = TrayService.labelFor(tile.item);
        return label.length > 0 ? label.charAt(0).toUpperCase() : "?";
    }

    signal menuRequested(var trayItem, Item anchor)

    implicitWidth: Theme.badgeHeight
    implicitHeight: Theme.badgeHeight
    radius: Theme.barItemRadius
    color: tile.pressed ? Qt.alpha(Theme.badgeFill, 0.34)
         : tile.menuOpen ? Qt.alpha(Theme.badgeFill, 0.24)
         : tile.hovered ? Theme.surfaceHover
         : "transparent"
    scale: tile.pressed ? 0.92 : tile.hovered ? 1.08 : 1.0

    Behavior on color {
        ColorAnimation { duration: Theme.durFast }
    }
    Behavior on scale {
        NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
    }

    IconImage {
        id: appIcon
        anchors.centerIn: parent
        implicitSize: tile.iconPx
        source: tile.item ? String(tile.item.icon ?? "") : ""
        mipmap: true
        asynchronous: true
        visible: !tile.iconMissing
        Component.onCompleted: if (appIcon.backer) appIcon.backer.cache = false
    }

    // Fallback monogram when an app registers a tray item without a resolvable icon.
    Rectangle {
        anchors.centerIn: parent
        visible: tile.iconMissing
        width: tile.iconPx
        height: tile.iconPx
        radius: width / 2
        color: Theme.surfaceHover

        Text {
            anchors.centerIn: parent
            text: tile.fallbackGlyph
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(9, Math.round(tile.iconPx * 0.62))
            font.weight: Font.Bold
        }
    }

    // Subtle urgent dot when an app flags Status.NeedsAttention.
    Rectangle {
        visible: TrayService.needsAttention(tile.item)
        width: Math.max(5, Math.round(Theme.badgeHeight * 0.22))
        height: width
        radius: width / 2
        color: Theme.urgent
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 2
        anchors.rightMargin: 2
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: event => {
            if (!tile.item)
                return;
            if (event.button === Qt.RightButton) {
                if (tile.item.hasMenu && tile.item.menu) {
                    tile.menuRequested(tile.item, tile);
                } else {
                    PopupService.close();
                    tile.item.activate();
                }
            } else if (event.button === Qt.MiddleButton) {
                PopupService.close();
                tile.item.secondaryActivate();
            } else if (tile.item.onlyMenu && tile.item.hasMenu && tile.item.menu) {
                tile.menuRequested(tile.item, tile);
            } else {
                PopupService.close();
                tile.item.activate();
            }
        }

        onWheel: event => {
            if (!tile.item)
                return;
            if (event.angleDelta.y !== 0)
                tile.item.scroll(event.angleDelta.y, false);
            else if (event.angleDelta.x !== 0)
                tile.item.scroll(event.angleDelta.x, true);
        }
    }
}
