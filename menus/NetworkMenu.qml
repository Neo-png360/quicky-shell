import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Wi-Fi panel backed by NetworkService: radio switch, status, scan results, disconnect.
DropdownPopup {
    id: root

    property bool _holding: false
    // Swap for "secured" if no emoji font is installed.
    readonly property string lockGlyph: "🔒"
    readonly property var shownNetworks: (root.isOpen || root.visible) ? (NetworkService.networks ?? []).slice(0, 8) : []

    function iconFor(strength) {
        return strength >= 50 ? "wifi" : "wifi-low";
    }

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        NetworkService.setMenuOpen(on);
        if (on && NetworkService.wifiEnabled && !NetworkService.scanning)
            NetworkService.scan();
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // ── Wired link (only while one is up) ───────────────────────
    RowLayout {
        visible: NetworkService.wiredConnected
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        ThemedIcon {
            name: "ethernet"
            color: Theme.accent
            size: Theme.menuIconSize
        }
        StyledText {
            Layout.fillWidth: true
            text: "Ethernet · " + NetworkService.wiredName
            elide: Text.ElideRight
        }
    }

    SwitchRow {
        Layout.fillWidth: true
        label: "Wi-Fi"
        checked: NetworkService.wifiEnabled
        enabled: !NetworkService.busy
        onToggled: c => NetworkService.setWifiEnabled(c)
    }

    // ── Status line ─────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        ThemedIcon {
            name: NetworkService.wifiEnabled && NetworkService.connected
                  ? root.iconFor(NetworkService.strength) : "wifi-off"
            color: NetworkService.connected ? Theme.accent : Theme.textDim
            size: Theme.menuIconSize
        }
        StyledText {
            Layout.fillWidth: true
            dim: true
            text: !NetworkService.wifiEnabled ? "Wi-Fi is off"
                : NetworkService.connected ? `Connected to ${NetworkService.ssid} · ${NetworkService.strength}%`
                : "Not connected"
        }
    }

    // ── "Networks" header with refresh button ───────────────────
    ColumnLayout {
        visible: NetworkService.wifiEnabled
        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true

            SectionHeader {
                Layout.fillWidth: true
                text: "Networks"
                showLine: false
            }

            Rectangle {
                implicitWidth: Theme.menuIconSize + 6
                implicitHeight: implicitWidth
                radius: Theme.badgeRadius
                color: refreshMouse.containsMouse ? Theme.surfaceHover : "transparent"

                ThemedIcon {
                    anchors.centerIn: parent
                    name: "refresh"
                    size: Math.round(Theme.menuIconSize * 0.8)
                    color: refreshMouse.containsMouse ? Theme.text : Theme.textDim

                    // alwaysRunToEnd finishes the turn, so the icon always rests upright.
                    RotationAnimation on rotation {
                        running: root.visible && NetworkService.scanning && Theme.animEnabled
                        from: 0
                        to: 360
                        duration: Theme.durSlow * 3
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                    }
                }

                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    enabled: !NetworkService.scanning
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetworkService.scan()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }
    }

    // ── Scan results (max 8) ────────────────────────────────────
    Repeater {
        model: NetworkService.wifiEnabled ? root.shownNetworks : []

        delegate: MenuButton {
            required property var modelData

            Layout.fillWidth: true
            icon: root.iconFor(modelData.strength)
            text: modelData.ssid
            trailingText: modelData.strength + "%" + (modelData.secure ? "  " + root.lockGlyph : "")
            highlighted: modelData.active
            enabled: !NetworkService.busy
            onClicked: {
                if (!modelData.active)
                    NetworkService.connect(modelData.ssid);
            }
        }
    }

    StyledText {
        visible: NetworkService.wifiEnabled && root.shownNetworks.length === 0
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: NetworkService.scanning ? "Scanning…" : "No networks found"
        dim: true
    }

    MenuButton {
        visible: NetworkService.wifiEnabled && NetworkService.connected
        Layout.fillWidth: true
        icon: "wifi-off"
        text: "Disconnect"
        danger: true
        enabled: !NetworkService.busy
        onClicked: NetworkService.disconnect()
    }

    StyledText {
        visible: !NetworkService.live
        Layout.fillWidth: true
        text: "Wi-Fi is off by default — toggle Wi-Fi above or enable in Settings → System"
        dim: true
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
    }
}
