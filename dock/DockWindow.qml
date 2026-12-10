import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

// Per-screen bottom App Dock window on WlrLayer.Top (below fullscreen apps & Overlay menus).
// Tightly sized around the rounded pill + top tooltip clearance; only the pill takes input.
PanelWindow {
    id: win

    property var targetScreen: null

    readonly property string screenName: targetScreen ? targetScreen.name : ""
    readonly property bool shown: DockService.shownOnScreen(win.screenName)
    readonly property int sidePad: Math.round(28 * Theme.fontScale)
    readonly property int topClearance: Math.round(40 * Theme.fontScale)
    readonly property int slideOffset: Math.round(20 * Theme.fontScale)

    property real openProgress: 0

    screen: win.targetScreen
    anchors.bottom: true
    margins.bottom: DockService.bottomMargin
    implicitWidth: Math.max(40, pill.implicitWidth + win.sidePad * 2)
    implicitHeight: Math.max(40, pill.implicitHeight + win.topClearance)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: false

    // Only the pill itself receives clicks; the tooltip headroom above stays 100% click-through.
    mask: Region { item: win.shown ? pill : null }

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quicky-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Theme.menuFrosted && win.visible ? blurRegion : null

    Region { id: blurRegion; item: pill }

    function _syncShown() {
        if (win.shown) {
            closeAnim.stop();
            win.visible = true;
            if (Theme.animEnabled) {
                openAnim.restart();
            } else {
                openAnim.stop();
                win.openProgress = 1;
            }
        } else {
            openAnim.stop();
            if (Theme.animEnabled && win.visible) {
                closeAnim.restart();
            } else {
                closeAnim.stop();
                win.openProgress = 0;
                win.visible = false;
            }
        }
    }

    Component.onCompleted: if (win.shown) win._syncShown()
    onShownChanged: win._syncShown()

    NumberAnimation {
        id: openAnim
        target: win; property: "openProgress"; to: 1
        duration: Theme.durNormal; easing.type: Theme.easing
    }

    NumberAnimation {
        id: closeAnim
        target: win; property: "openProgress"; to: 0
        duration: Theme.durFast; easing.type: Easing.InCubic
        onFinished: if (!win.shown) win.visible = false
    }

    Rectangle {
        id: pill

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        implicitWidth: DockService.pillWidth
        implicitHeight: DockService.pillHeight
        width: implicitWidth
        height: implicitHeight
        radius: Math.max(Theme.islandRadius + 4, 14)
        color: Theme.menuBg
        border.width: Theme.thinBorderWidth
        border.color: Theme.menuBorder
        opacity: win.openProgress
        scale: 0.94 + 0.06 * win.openProgress
        transformOrigin: Item.Bottom
        transform: Translate { y: (1 - win.openProgress) * win.slideOffset }

        Behavior on color { ColorAnimation { duration: Theme.durNormal } }

        FrostSheen { strength: Theme.menuFrostStrength }

        Row {
            id: itemsRow
            anchors.centerIn: parent
            spacing: DockService.tileGap

            Repeater {
                model: DockService.entries

                delegate: DockItem {
                    required property var modelData
                    entry: modelData
                    tileSize: DockService.tileSize
                }
            }
        }
    }
}
