import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Network panel in 2 cards:
//   1. Top connection card (Ethernet or active Wi-Fi status + Wi-Fi switch)
//   2. Bottom Wi-Fi networks card (networks list when Wi-Fi is on, or "Wi-Fi is off")
DropdownPopup {
    id: root

    property bool _holding: false
    // Swap for "secured" if no emoji font is installed.
    readonly property string lockGlyph: "🔒"
    readonly property var shownNetworks: (root.isOpen || root.visible) ? (NetworkService.networks ?? []).slice(0, 8) : []
    readonly property string topIcon: NetworkService.wiredConnected ? "ethernet"
        : NetworkService.wifiEnabled && NetworkService.connected ? root.iconFor(NetworkService.strength)
        : "wifi-off"
    readonly property string topTitle: NetworkService.wiredConnected ? "Ethernet"
        : NetworkService.wifiEnabled && NetworkService.connected ? NetworkService.ssid
        : "Wi-Fi"
    readonly property string topDetail: NetworkService.wiredConnected
        ? (NetworkService.wiredName || "Connected")
        : !NetworkService.wifiEnabled ? "Disconnected"
        : NetworkService.connected ? ("Connected · " + NetworkService.strength + "%")
        : "Not connected"

    function iconFor(strength) {
        return strength >= 50 ? "wifi" : "wifi-low";
    }

    function _hold(on) {
        if (on === root._holding) return;
        root._holding = on;
        NetworkService.setMenuOpen(on);
        if (on && NetworkService.wifiEnabled && !NetworkService.scanning)
            NetworkService.scan();
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // ── Card 1: Connection status (Ethernet / Wi-Fi) + Wi-Fi toggle ──
    MenuCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.8)

            ThemedIcon {
                name: root.topIcon
                color: (NetworkService.wiredConnected || NetworkService.connected) ? Theme.badgeFill : Theme.textDim
                size: Math.round(Theme.menuIconSize * 1.2)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: root.topTitle
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.topDetail
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        SwitchRow {
            Layout.fillWidth: true
            label: "Wi-Fi"
            checked: NetworkService.wifiEnabled
            enabled: !NetworkService.busy
            onToggled: c => NetworkService.setWifiEnabled(c)
        }
    }

    // ── Card 2: Wi-Fi networks (or "Wi-Fi is off") ──────────────
    MenuCard {
        RowLayout {
            visible: !NetworkService.wifiEnabled
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.6)

            ThemedIcon {
                name: "wifi-off"
                color: Theme.textDim
                size: Theme.menuIconSize
            }
            StyledText {
                Layout.fillWidth: true
                dim: true
                text: "Wi-Fi is off"
            }
        }

        StyledText {
            visible: NetworkService.conflictWarning !== ""
            Layout.fillWidth: true; text: NetworkService.conflictWarning
            color: Theme.urgent; wrapMode: Text.WordWrap; font.pixelSize: Theme.menuFontSizeSmall
        }

        StyledText {
            visible: !NetworkService.wifiEnabled && NetworkService.conflictWarning === ""
            Layout.fillWidth: true; dim: true; wrapMode: Text.WordWrap; font.pixelSize: Theme.menuFontSizeSmall
            text: !NetworkService.live ? "Wi-Fi is off by default — toggle above or enable in Settings → System"
                : NetworkService.backend === "none" ? "No active Wi-Fi daemon detected (NetworkManager or iwd)"
                : "Backend: " + NetworkService.backendLabel
        }

        RowLayout {
            visible: NetworkService.wifiEnabled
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
                        from: 0; to: 360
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
                onClicked: if (!modelData.active) NetworkService.connect(modelData.ssid)
            }
        }

        StyledText {
            visible: NetworkService.wifiEnabled && root.shownNetworks.length === 0
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
            text: NetworkService.scanning ? "Scanning…" : "No networks found"; dim: true
        }

        MenuButton {
            visible: NetworkService.wifiEnabled && NetworkService.connected
            Layout.fillWidth: true; icon: "wifi-off"; text: "Disconnect"; danger: true
            enabled: !NetworkService.busy; onClicked: NetworkService.disconnect()
        }
    }
}
