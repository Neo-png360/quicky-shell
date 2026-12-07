import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Root of every menu. A full-screen, transparent OVERLAY layer surface (not an xdg_popup):
// it takes the keyboard (exclusive) while open, so text fields work and Escape closes it.
// Clicks below the bar that miss the panel close the menu. The bar row itself is left
// click-through (mask), so another bar button can be clicked straight away. The bar window
// never resizes. Open/close goes through PopupService (one menu at a time).
PanelWindow {
    id: popup

    // ── Contract (set by the module that owns the menu) ─────────
    property string menuName: ""
    property string screenName: ""
    property Item anchorItem: null
    property var barWindow: null
    property real panelWidth: Theme.menuWidth
    property real topOffset: Theme.menuGap                // gap between the bar and the panel
    // Qt.AlignHCenter (under the anchor), Qt.AlignLeft (flush with the anchor's island, left),
    // Qt.AlignRight (flush with its island, right).
    property int align: Qt.AlignHCenter
    property bool centered: false                         // middle of the screen (launcher)
    property bool dim: false                              // darken everything behind the panel
    property int panelBorderWidth: Theme.thinBorderWidth  // 1 px max (0 when borders are off)
    default property alias content: column.data

    readonly property string menuId: PopupService.makeId(menuName, screenName)
    readonly property bool isOpen: PopupService.isOpen(menuId)
    readonly property real barBottom: Theme.barOuterHeight

    function toggle() { PopupService.toggle(menuId); }
    function open() { PopupService.open(menuId); }
    function close() { PopupService.closeIf(menuId); }

    // Anchor position in screen coordinates (the bar spans the full screen width).
    property real _anchorLeft: 0
    property real _anchorWidth: 0
    function _place() {
        if (!popup.anchorItem)
            return;
        popup._anchorLeft = popup.anchorItem.mapToItem(null, 0, 0).x;
        popup._anchorWidth = popup.anchorItem.width;
    }
    readonly property real _panelX: {
        const w = popup.width, pw = popup.panelWidth, m = Theme.edgeMargin;
        let x;
        if (popup.centered)
            x = (w - pw) / 2;
        else if (popup.align === Qt.AlignLeft)
            x = popup._anchorLeft - Theme.islandPadding;
        else if (popup.align === Qt.AlignRight)
            x = popup._anchorLeft + popup._anchorWidth + Theme.islandPadding - pw;
        else
            x = popup._anchorLeft + popup._anchorWidth / 2 - pw / 2;
        return Math.round(Math.max(m, Math.min(x, w - pw - m)));
    }

    screen: popup.barWindow?.screen ?? null
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: false
    // Only the area below the bar takes input, and only while open (fade-out is click-through).
    mask: Region { item: popup.isOpen ? catcher : null }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-menu"
    WlrLayershell.keyboardFocus: popup.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onIsOpenChanged: {
        if (popup.isOpen) {
            popup._place();
            closeAnim.stop();
            popup.visible = true;
            if (Theme.animEnabled) {
                openAnim.restart();
            } else {
                openAnim.stop();
                panel.openProgress = 1;
            }
            panel.forceActiveFocus();
        } else {
            openAnim.stop();
            if (Theme.animEnabled && popup.visible) {
                closeAnim.restart();
            } else {
                closeAnim.stop();
                panel.openProgress = 0;
                popup.visible = false;
            }
        }
    }

    // Open with OutCubic, close with faster InCubic so content & background stay crisp together
    // and vanish on the exact final frame without leaving an empty blurred ghost box behind.
    NumberAnimation {
        id: openAnim
        target: panel; property: "openProgress"; to: 1
        duration: Theme.durNormal; easing.type: Theme.easing
    }

    NumberAnimation {
        id: closeAnim
        target: panel; property: "openProgress"; to: 0
        duration: Theme.durFast; easing.type: Easing.InCubic
        onFinished: if (!popup.isOpen) popup.visible = false
    }

    // Everything below the bar: click outside the panel = close.
    Rectangle {
        id: catcher
        anchors.fill: parent
        anchors.topMargin: popup.barBottom
        color: popup.dim ? Qt.alpha("#000000", 0.35) : "transparent"
        opacity: panel.openProgress

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: popup.close()
        }
    }

    Item {
        id: panel

        property real openProgress: 0

        readonly property real naturalHeight: column.implicitHeight + Theme.menuPadding * 2
        x: popup._panelX
        y: popup.centered ? Math.round(Math.max(popup.barBottom + popup.topOffset, popup.height * 0.22))
                          : popup.barBottom + popup.topOffset
        width: popup.panelWidth
        height: popup.height > 0 ? Math.max(0, Math.min(naturalHeight, popup.height - y - Theme.menuGap * 2))
                                 : naturalHeight
        opacity: openProgress
        scale: 0.96 + 0.04 * openProgress
        transformOrigin: popup.centered ? Item.Center : Item.Top
        // Flatten panel + contents into one temporary layer ONLY while animating so background
        // and inner widgets fade at the exact same rate, using zero extra VRAM at rest.
        layer.enabled: Theme.menuShadow === 0 && openProgress > 0 && openProgress < 1
        focus: true
        Keys.onEscapePressed: popup.close()

        transform: Translate {
            y: (1 - panel.openProgress) * -10
        }

        // Swallow clicks on the panel background so they don't reach the catcher.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Rectangle {
            id: bg
            anchors.fill: parent
            radius: Theme.menuRadius
            color: Theme.menuBg
            border.width: popup.panelBorderWidth
            border.color: Theme.menuBorder

            // Soft drop shadow (disabled when Mango blur_layer is on or popup is hidden).
            layer.enabled: popup.visible && Theme.menuShadow > 0
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#000000"
                shadowOpacity: Theme.menuShadow
                blurMax: 12
                shadowBlur: 0.75
                shadowVerticalOffset: 2
            }
        }

        ColumnLayout {
            id: column
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.menuPadding
            spacing: Theme.menuSpacing
        }
    }
}
