import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Themed notification popups on the focused monitor, at ConfigService.options.notifPosition
// (top-left / top-center / top-right / bottom-left / bottom-right). Own overlay layer surface;
// only the cards take input (mask), the gaps are click-through.
PanelWindow {
    id: win

    readonly property string position: ConfigService.options.notifPosition
    readonly property bool atBottom: win.position.startsWith("bottom")
    readonly property var targetScreen: {
        const screens = Array.from(Quickshell.screens);
        return screens.find(s => s.name === MangoService.focusedMonitor) ?? screens[0] ?? null;
    }
    // Newest card nearest the screen edge it sits on.
    readonly property var cards: win.atBottom ? NotificationService.popups.slice().reverse()
                                              : NotificationService.popups

    screen: win.targetScreen
    visible: NotificationService.enabled && NotificationService.popups.length > 0
    anchors.top: !win.atBottom
    anchors.bottom: win.atBottom
    anchors.left: win.position.endsWith("left")
    anchors.right: win.position.endsWith("right")
    margins.top: Theme.barOuterHeight + Theme.menuGap
    margins.bottom: Theme.edgeMargin + Theme.menuGap
    margins.left: Theme.edgeMargin + Theme.menuGap
    margins.right: Theme.edgeMargin + Theme.menuGap
    implicitWidth: Theme.notifWidth
    implicitHeight: Math.max(1, stack.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region { item: stack }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    BackgroundEffect.blurRegion: Theme.menuFrosted && win.visible ? blurRegion : null

    Region {
        id: blurRegion
        item: stack
    }

    ColumnLayout {
        id: stack
        width: parent.width
        spacing: Theme.menuSpacing

        Repeater {
            model: win.cards

            delegate: NotificationCard {
                required property var modelData
                Layout.fillWidth: true
                notification: modelData
            }
        }
    }
}
