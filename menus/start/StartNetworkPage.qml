import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Simple 2-card Network page for StartMenu (matching reference sketch):
//   Card 1: Big icon on left + stacked WIFI toggle pill and ETHERNET status pill
//   Card 2: Scrollable NETWORKS list (or "Wi-Fi is off")
ColumnLayout {
    id: root

    property bool active: true
    readonly property string lockGlyph: "🔒"
    readonly property var shownNetworks: root.active ? (NetworkService.networks ?? []).slice(0, 10) : []
    readonly property string heroIcon: NetworkService.wiredConnected ? "ethernet"
        : NetworkService.wifiEnabled && NetworkService.connected
          ? (NetworkService.strength >= 50 ? "wifi" : "wifi-low") : "wifi-off"

    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Theme.menuSpacing

    // ── Card 1: Big icon + WIFI / ETHERNET stacked pills ────────
    MenuCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuPadding * 1.1)

            Rectangle {
                implicitWidth: Math.round(68 * Theme.fontScale)
                implicitHeight: implicitWidth
                radius: Theme.menuRadius
                color: Theme.surface

                ThemedIcon {
                    anchors.centerIn: parent
                    name: root.heroIcon
                    size: Math.round(36 * Theme.fontScale)
                    color: (NetworkService.wiredConnected || NetworkService.connected) ? Theme.badgeFill : Theme.textDim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.menuSpacing * 0.65)

                MenuButton {
                    Layout.fillWidth: true
                    icon: NetworkService.wifiEnabled ? "wifi" : "wifi-off"
                    text: "Wi-Fi"
                    trailingText: !NetworkService.wifiEnabled ? "Off"
                                : NetworkService.connected ? NetworkService.ssid : "On"
                    highlighted: NetworkService.wifiEnabled
                    enabled: !NetworkService.busy
                    onClicked: NetworkService.toggleWifi()
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.menuRowHeight
                    radius: Theme.badgeRadius
                    color: NetworkService.wiredConnected ? Theme.badgeFill : Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.menuPadding * 0.8
                        anchors.rightMargin: Theme.menuPadding * 0.8
                        spacing: Theme.menuSpacing

                        ThemedIcon {
                            name: "ethernet"
                            size: Theme.menuIconSize
                            color: NetworkService.wiredConnected ? Theme.badgeFg : Theme.textDim
                        }
                        StyledText {
                            text: "Ethernet"
                            color: NetworkService.wiredConnected ? Theme.badgeFg : Theme.text
                            Layout.fillWidth: true
                        }
                        StyledText {
                            text: NetworkService.wiredConnected
                                ? (NetworkService.wiredName || "Connected") : "Disconnected"
                            color: NetworkService.wiredConnected ? Qt.alpha(Theme.badgeFg, 0.8) : Theme.textDim
                            font.pixelSize: Theme.menuFontSizeSmall
                        }
                    }
                }
            }
        }
    }

    // ── Card 2: Networks list (or Wi-Fi is off) ─────────────────
    MenuCard {
        Layout.fillHeight: true

        RowLayout {
            Layout.fillWidth: true

            SectionHeader {
                Layout.fillWidth: true
                text: "Networks"
                showLine: false
            }

            Rectangle {
                visible: NetworkService.wifiEnabled
                implicitWidth: Theme.menuIconSize + 6
                implicitHeight: implicitWidth
                radius: Theme.badgeRadius
                color: refArea.containsMouse ? Theme.surfaceHover : "transparent"

                ThemedIcon {
                    anchors.centerIn: parent
                    name: "refresh"
                    size: Math.round(Theme.menuIconSize * 0.8)
                    color: refArea.containsMouse ? Theme.text : Theme.textDim

                    RotationAnimation on rotation {
                        running: root.active && NetworkService.scanning && Theme.animEnabled
                        from: 0; to: 360
                        duration: Theme.durSlow * 3
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                    }
                }
                MouseArea {
                    id: refArea
                    anchors.fill: parent
                    enabled: !NetworkService.scanning
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetworkService.scan()
                }
            }
        }

        StyledText {
            visible: !NetworkService.wifiEnabled
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Wi-Fi is off"
            dim: true
        }

        StyledText {
            visible: NetworkService.conflictWarning !== ""
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap; text: NetworkService.conflictWarning
            color: Theme.urgent; font.pixelSize: Theme.menuFontSizeSmall
        }

        StyledText {
            visible: !NetworkService.wifiEnabled && NetworkService.conflictWarning === ""
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: !NetworkService.live ? "Click Wi-Fi above to turn it on"
                : NetworkService.backend === "none" ? "No active Wi-Fi daemon (NetworkManager or iwd)"
                : "Backend: " + NetworkService.backendLabel
            dim: true; font.pixelSize: Theme.menuFontSizeSmall
        }

        Repeater {
            model: NetworkService.wifiEnabled ? root.shownNetworks : []

            delegate: MenuButton {
                required property var modelData
                Layout.fillWidth: true
                icon: modelData.strength >= 50 ? "wifi" : "wifi-low"
                text: modelData.ssid
                trailingText: modelData.strength + "%" + (modelData.secure ? "  " + root.lockGlyph : "")
                highlighted: modelData.active
                enabled: !NetworkService.busy
                onClicked: if (!modelData.active) NetworkService.connect(modelData.ssid)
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
    }
}
