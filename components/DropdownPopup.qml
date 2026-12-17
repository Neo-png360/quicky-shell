import QtQuick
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
    // Qt.AlignHCenter (under anchor), Qt.AlignLeft / Qt.AlignRight (flush with island edge).
    property int align: Qt.AlignHCenter
    property bool centerX: false                          // horizontally centered below the bar
    property bool centered: false                         // middle of the screen (launcher)
    property bool dim: false                              // darken everything behind the panel
    property int panelBorderWidth: Theme.thinBorderWidth
    property bool showFooter: false
    property bool handlesTab: false
    property bool dropFromTop: false
    default property alias content: column.data
    property alias footer: footerCol.data

    readonly property string menuId: menuName !== "" ? PopupService.makeId(menuName, screenName) : ""
    readonly property bool isOpen: PopupService.isOpen(menuId)
    readonly property real barBottom: Theme.barOuterHeight
    readonly property bool _kbdCutout: popup.isOpen && popup.screenName !== "" && KeyboardService.shownOnScreen(popup.screenName) && KeyboardService.panelHeight > 0
    readonly property bool _dockCutout: popup.isOpen && !popup.dim && !popup._kbdCutout && popup.screenName !== "" && DockService.shownOnScreen(popup.screenName)
    readonly property var _bot: popup._kbdCutout ? ({ w: KeyboardService.panelWidth, h: KeyboardService.panelHeight, m: KeyboardService.bottomMargin })
        : popup._dockCutout ? ({ w: DockService.pillWidth, h: DockService.pillHeight, m: DockService.bottomMargin }) : null

    function toggle() { if (menuId !== "") PopupService.toggle(menuId); }
    function open() { if (menuId !== "") PopupService.open(menuId); }
    function close() { PopupService.closeIf(menuId); }
    function focusPanel() { panel.forceActiveFocus(); }

    property real _anchorLeft: 0
    property real _anchorWidth: 0
    function _place() {
        if (!popup.anchorItem) return;
        popup._anchorLeft = popup.anchorItem.mapToItem(null, 0, 0).x;
        popup._anchorWidth = popup.anchorItem.width;
    }
    onAnchorItemChanged: if (popup.isOpen) popup._place()
    readonly property real _clampedWidth: popup.width > 0
        ? Math.min(popup.panelWidth, Math.max(200, popup.width - Theme.edgeMargin * 2))
        : popup.panelWidth
    readonly property real _panelX: {
        const w = popup.width, pw = popup._clampedWidth, m = Theme.edgeMargin;
        let x;
        if (popup.centered || popup.centerX) x = (w - pw) / 2;
        else if (popup.align === Qt.AlignLeft) x = popup._anchorLeft - Theme.islandPadding;
        else if (popup.align === Qt.AlignRight) x = popup._anchorLeft + popup._anchorWidth + Theme.islandPadding - pw;
        else x = popup._anchorLeft + popup._anchorWidth / 2 - pw / 2;
        return Math.round(Math.max(m, Math.min(x, w - pw - m)));
    }

    screen: popup.barWindow?.screen ?? null
    anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: false
    mask: Region {
        item: popup.isOpen ? catcher : null
        Region {
            x: popup._bot ? Math.round((popup.width - popup._bot.w) / 2) - 4 : 0
            y: popup._bot ? Math.max(0, Math.round(popup.height - popup._bot.m - popup._bot.h) - 4) : 0
            width: popup._bot ? popup._bot.w + 8 : 0
            height: popup._bot ? popup._bot.h + 8 : 0
            intersection: Intersection.Subtract
        }
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-menu"
    WlrLayershell.keyboardFocus: popup.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Theme.menuFrosted && popup.visible && panel.openProgress > 0.05 ? blurRegion : null

    Region { id: blurRegion; item: bg; Region { item: footerBg.visible ? footerBg : null } }

    signal closed()
    signal tabRequested(bool backwards)

    function _syncOpen() {
        if (popup.isOpen) {
            popup._place(); closeAnim.stop(); popup.visible = true;
            if (Theme.animEnabled) openAnim.restart();
            else { openAnim.stop(); panel.openProgress = 1; }
            panel.forceActiveFocus();
        } else {
            openAnim.stop();
            if (Theme.animEnabled && popup.visible) closeAnim.restart();
            else { closeAnim.stop(); panel.openProgress = 0; popup.visible = false; popup.closed(); }
        }
    }

    Component.onCompleted: if (popup.isOpen) popup._syncOpen()
    Component.onDestruction: PopupService.closeIf(popup.menuId)
    onIsOpenChanged: popup._syncOpen()

    NumberAnimation {
        id: openAnim; target: panel; property: "openProgress"; to: 1
        duration: popup.dropFromTop ? Theme.durSlow : Theme.durNormal; easing.type: Theme.easing
    }
    NumberAnimation {
        id: closeAnim; target: panel; property: "openProgress"; to: 0
        duration: popup.dropFromTop ? Theme.durNormal : Theme.durFast; easing.type: Easing.InCubic
        onFinished: { if (!popup.isOpen) { popup.visible = false; popup.closed(); } }
    }

    Rectangle {
        id: catcher
        anchors.fill: parent; anchors.topMargin: popup.barBottom
        color: popup.dim ? Theme.backdropDim : "transparent"
        opacity: panel.openProgress
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: popup.close() }
    }

    Item {
        id: panel

        property real openProgress: 0

        readonly property int footerPad: Math.round(Theme.menuPadding * 0.7)
        readonly property real naturalHeight: column.implicitHeight + Theme.menuPadding * 2
        readonly property real bottomPad: popup._kbdCutout ? KeyboardService.reservedBottom : popup._dockCutout ? DockService.reservedBottom : Theme.menuGap * 2
        readonly property real footerNatural: popup.showFooter && footerCol.implicitHeight > 0
            ? footerCol.implicitHeight + footerPad * 2 : 0
        readonly property real availH: popup.height > 0 ? Math.max(0, popup.height - y - bottomPad) : naturalHeight + footerNatural + Theme.menuSpacing
        readonly property real reservedFooter: footerNatural > 0
            ? Math.min(footerNatural, Math.max(Math.round(64 * Theme.fontScale), Math.round(availH * 0.45))) + Theme.menuSpacing
            : 0
        readonly property real mainHeight: popup.height > 0
            ? Math.max(0, Math.min(naturalHeight, availH - reservedFooter))
            : naturalHeight
        readonly property real footerHeight: footerNatural > 0
            ? Math.max(0, Math.min(footerNatural, availH - mainHeight - Theme.menuSpacing)) : 0

        x: popup._panelX
        y: popup.centered ? Math.round(Math.max(popup.barBottom + popup.topOffset, popup.height * 0.22))
                          : popup.barBottom + popup.topOffset
        width: popup._clampedWidth
        height: mainHeight + (footerHeight > 0 ? Theme.menuSpacing + footerHeight : 0)
        opacity: popup.dropFromTop ? Math.min(1, openProgress * 2.2) : openProgress
        scale: popup.dropFromTop ? 1.0 : (0.96 + 0.04 * openProgress)
        transformOrigin: popup.centered ? Item.Center : Item.Top
        layer.enabled: openProgress > 0 && openProgress < 1
        focus: true
        Keys.onEscapePressed: popup.close()
        Keys.onTabPressed: event => { if (popup.handlesTab) { event.accepted = true; popup.tabRequested(false); } }
        Keys.onBacktabPressed: event => { if (popup.handlesTab) { event.accepted = true; popup.tabRequested(true); } }
        transform: Translate {
            y: popup.dropFromTop ? -(panel.y + Math.max(180, panel.height)) * (1 - panel.openProgress)
                                 : (1 - panel.openProgress) * -10
        }

        Rectangle {
            id: bg
            width: panel.width; height: panel.mainHeight; radius: Theme.menuRadius
            color: Theme.menuBg; border.width: popup.panelBorderWidth; border.color: Theme.menuBorder
            clip: true
            Behavior on color { enabled: Theme.animEnabled; ColorAnimation { duration: Theme.durNormal } }
            FrostSheen { strength: Theme.menuFrostStrength }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            ColumnLayout {
                id: column
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: Theme.menuPadding; spacing: Theme.menuSpacing
            }
        }

        Rectangle {
            id: footerBg
            visible: panel.footerHeight > 0
            y: panel.mainHeight + Theme.menuSpacing
            width: panel.width; height: panel.footerHeight; radius: Theme.menuRadius
            color: Theme.menuBg; border.width: popup.panelBorderWidth; border.color: Theme.menuBorder
            clip: true
            Behavior on color { enabled: Theme.animEnabled; ColorAnimation { duration: Theme.durNormal } }
            FrostSheen { strength: Theme.menuFrostStrength }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            ColumnLayout {
                id: footerCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: panel.footerPad; spacing: Theme.menuSpacing
            }
        }
    }
}
