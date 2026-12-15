import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"
import "../network"

// Simple 2-card Network page for StartMenu:
//   Card 1: Big icon on left + stacked WIFI toggle pill and ETHERNET status pill
//   Card 2: Inline connect/add-network prompt & scrollable NETWORKS list
ColumnLayout {
    id: root

    property bool active: true
    readonly property var shownNetworks: root.active ? (NetworkService.networks ?? []).slice(0, 10) : []
    readonly property string heroIcon: NetworkService.wiredConnected ? "ethernet"
        : NetworkService.wifiEnabled && NetworkService.connected
          ? (NetworkService.strength >= 50 ? "wifi" : "wifi-low") : "wifi-off"

    onActiveChanged: if (!active) NetworkService.closePrompt()
    spacing: Theme.menuSpacing

    // ── Card 1: Big icon + WIFI / ETHERNET stacked pills ────────
    MenuCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuPadding * 1.1)

            Rectangle {
                implicitWidth: Math.round(68 * Theme.fontScale); implicitHeight: implicitWidth
                radius: Theme.menuRadius; color: Theme.surface

                ThemedIcon {
                    anchors.centerIn: parent; name: root.heroIcon
                    size: Math.round(36 * Theme.fontScale)
                    color: (NetworkService.wiredConnected || NetworkService.connected) ? Theme.badgeFill : Theme.textDim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.menuSpacing * 0.65)

                MenuButton {
                    Layout.fillWidth: true
                    icon: NetworkService.wifiEnabled ? "wifi" : "wifi-off"; text: "Wi-Fi"
                    trailingText: !NetworkService.wifiEnabled ? "Off"
                                : NetworkService.connected ? NetworkService.ssid : "On"
                    highlighted: NetworkService.wifiEnabled; enabled: !NetworkService.busy
                    onClicked: NetworkService.toggleWifi()
                }

                Rectangle {
                    Layout.fillWidth: true; implicitHeight: Theme.menuRowHeight
                    radius: Theme.badgeRadius
                    color: NetworkService.wiredConnected ? Theme.badgeFill : Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.menuPadding * 0.8; anchors.rightMargin: Theme.menuPadding * 0.8
                        spacing: Theme.menuSpacing

                        ThemedIcon {
                            name: "ethernet"; size: Theme.menuIconSize
                            color: NetworkService.wiredConnected ? Theme.badgeFg : Theme.textDim
                        }
                        StyledText {
                            text: "Ethernet"; Layout.fillWidth: true
                            color: NetworkService.wiredConnected ? Theme.badgeFg : Theme.text
                        }
                        StyledText {
                            text: NetworkService.wiredConnected ? (NetworkService.wiredName || "Connected") : "Disconnected"
                            color: NetworkService.wiredConnected ? Qt.alpha(Theme.badgeFg, 0.8) : Theme.textDim
                            font.pixelSize: Theme.menuFontSizeSmall
                        }
                    }
                }
            }
        }
    }

    // ── Card 2: Networks list + connect/add-network prompt ──────
    MenuCard {
        Layout.fillHeight: true

        RowLayout {
            Layout.fillWidth: true
            SectionHeader { Layout.fillWidth: true; text: "Networks"; showLine: false }
            CircleIconButton {
                visible: NetworkService.wifiEnabled; icon: "refresh"
                enabled: !NetworkService.scanning; spinning: root.active && NetworkService.scanning
                onClicked: NetworkService.scan()
            }
        }

        StyledText {
            visible: !NetworkService.wifiEnabled
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Wi-Fi is off"; dim: true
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
                : NetworkService.backend === "none" ? "No active Wi-Fi daemon (NetworkManager, iwd, or wpa_supplicant)"
                : "Backend: " + NetworkService.backendLabel
            dim: true; font.pixelSize: Theme.menuFontSizeSmall
        }

        WifiConnectPrompt { visible: NetworkService.wifiEnabled && NetworkService.promptOpen }

        StyledText {
            visible: NetworkService.wifiEnabled && !NetworkService.promptOpen && NetworkService.lastError !== ""
            Layout.fillWidth: true; wrapMode: Text.WordWrap; text: NetworkService.lastError
            color: Theme.urgent; font.pixelSize: Theme.menuFontSizeSmall
        }

        ListView {
            id: netList
            visible: NetworkService.wifiEnabled && root.shownNetworks.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, Math.round(200 * Theme.fontScale))
            clip: true; spacing: Math.round(Theme.menuSpacing * 0.5)
            boundsBehavior: Flickable.StopAtBounds
            model: NetworkService.wifiEnabled ? root.shownNetworks : []

            delegate: MenuButton {
                required property var modelData
                readonly property bool isConnecting: NetworkService.connectingSsid === modelData.ssid

                width: netList.width
                icon: modelData.strength >= 50 ? "wifi" : "wifi-low"
                text: modelData.ssid
                trailingText: isConnecting ? "Connecting…" : (modelData.strength + "%")
                trailingIcon: modelData.secure ? "lock" : ""
                highlighted: modelData.active; enabled: !NetworkService.busy
                onClicked: if (!modelData.active) NetworkService.connect(modelData.ssid, modelData.secure)
            }
        }

        StyledText {
            visible: NetworkService.wifiEnabled && root.shownNetworks.length === 0
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
            text: NetworkService.scanning ? "Scanning…" : "No networks found"; dim: true
        }

        MenuButton {
            visible: NetworkService.wifiEnabled && !NetworkService.promptOpen
            Layout.fillWidth: true; icon: "wifi"; text: "Add new network…"
            enabled: !NetworkService.busy
            onClicked: NetworkService.openPrompt("", true)
        }

        MenuButton {
            visible: NetworkService.wifiEnabled && NetworkService.connected
            Layout.fillWidth: true; icon: "wifi-off"; text: "Disconnect"
            danger: true; enabled: !NetworkService.busy
            onClicked: NetworkService.disconnect()
        }
    }
}
