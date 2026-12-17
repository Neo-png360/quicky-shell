import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "KeyboardLayouts.js" as Layouts

// Per-screen bottom virtual on-screen keyboard on WlrLayer.Overlay with WlrKeyboardFocus.None
// so tapping keys never steals focus from the active app or DropdownPopup text input.
PanelWindow {
    id: win

    property var targetScreen: null

    readonly property string screenName: targetScreen ? targetScreen.name : ""
    readonly property bool shown: KeyboardService.shownOnScreen(win.screenName)
    readonly property real screenW: targetScreen ? targetScreen.width : 1280
    readonly property real screenH: targetScreen ? targetScreen.height : 720
    readonly property bool compact: screenW < 760
    readonly property real pad: Math.round((compact ? 6 : 10) * Theme.fontScale)
    readonly property real keyGap: Math.round((compact ? 4 : 6) * Theme.fontScale)
    readonly property real headerH: Math.round(24 * Theme.fontScale)
    readonly property real maxPanelW: Math.min(screenW - Theme.edgeMargin * 2, Math.round(980 * Theme.fontScale))
    readonly property real maxKeyH: Math.floor((screenH * (compact ? 0.36 : 0.34) - pad * 2 - headerH - keyGap * 5) / 5)
    readonly property real keyH: Math.max(30, Math.min(Math.round((compact ? 44 : 46) * Theme.fontScale), maxKeyH))
    readonly property var rows: Layouts.rowsFor(KeyboardService.layer, compact)

    property real openProgress: 0

    function _syncMetrics() {
        if (win.shown) {
            KeyboardService.panelWidth = panel.width;
            KeyboardService.panelHeight = panel.height;
        }
    }

    function _syncShown() {
        if (win.shown) {
            closeAnim.stop();
            win.visible = true;
            win._syncMetrics();
            if (Theme.animEnabled) openAnim.restart();
            else { openAnim.stop(); win.openProgress = 1; }
        } else {
            openAnim.stop();
            if (Theme.animEnabled && win.visible) closeAnim.restart();
            else { closeAnim.stop(); win.openProgress = 0; win.visible = false; }
        }
    }

    screen: win.targetScreen
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitHeight: Math.max(120, panel.implicitHeight + KeyboardService.bottomMargin + Math.round(8 * Theme.fontScale))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: false

    mask: Region { item: win.shown ? panel : null }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quicky-keyboard"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Theme.menuFrosted && win.visible && win.openProgress > 0.05 ? blurRegion : null

    Region { id: blurRegion; item: panel }

    Component.onCompleted: if (win.shown) win._syncShown()
    onShownChanged: win._syncShown()
    onWidthChanged: win._syncMetrics()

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
        id: panel

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: KeyboardService.bottomMargin
        width: Math.max(280, win.maxPanelW)
        implicitHeight: col.implicitHeight + win.pad * 2
        height: implicitHeight
        radius: Math.max(Theme.menuRadius, 12)
        color: Theme.menuBg
        border.width: Theme.thinBorderWidth
        border.color: Theme.menuBorder
        opacity: win.openProgress
        layer.enabled: win.openProgress > 0 && win.openProgress < 1
        transform: Translate { y: (1 - win.openProgress) * (panel.height + 24) }

        onWidthChanged: win._syncMetrics()
        onHeightChanged: win._syncMetrics()

        FrostSheen { strength: Theme.menuFrostStrength }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: win.pad
            spacing: win.keyGap

            // ── Compact top utility strip ───────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: win.headerH
                spacing: win.keyGap

                ThemedIcon {
                    name: "keyboard"
                    size: Math.round(Theme.menuIconSize * 0.85)
                    color: Theme.badgeFill
                }
                StyledText {
                    text: KeyboardService.backend === "none"
                        ? "Install wtype (or ydotool) to type into apps"
                        : (LayoutService.currentLabel || "QWERTY")
                          + (KeyboardService.capsLock ? " · CAPS" : "")
                          + (TouchService.tabletMode ? " · Tablet" : "")
                    font.pixelSize: Theme.menuFontSizeSmall
                    color: KeyboardService.backend === "none" ? Theme.urgent : Theme.textDim
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                CircleIconButton {
                    icon: "close"
                    size: win.headerH
                    iconSize: Math.round(win.headerH * 0.55)
                    onClicked: KeyboardService.hide()
                }
            }

            // ── Key rows ────────────────────────────────────────
            Repeater {
                model: win.rows

                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: win.keyGap

                    Repeater {
                        model: modelData

                        delegate: KeyboardKey {
                            required property var modelData
                            spec: modelData
                            keyHeight: win.keyH
                            compact: win.compact
                        }
                    }
                }
            }
        }
    }
}
