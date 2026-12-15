import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "network"

// Network panel:
//   1. Top connection banner (Ethernet or active Wi-Fi status)
//   2. Wi-Fi toggle, inline connect/add-network prompt & networks card
DropdownPopup {
    id: root

    property bool _holding: false
    readonly property var shownNetworks: (root.isOpen || root.visible) ? (NetworkService.networks ?? []).slice(0, 8) : []
    readonly property string topIcon: NetworkService.wiredConnected ? "ethernet"
        : NetworkService.wifiEnabled && NetworkService.connected ? root.iconFor(NetworkService.strength)
        : "wifi-off"
    readonly property string topTitle: NetworkService.wiredConnected ? "Ethernet" : "Wi-Fi"
    readonly property string topDetail: NetworkService.wiredConnected
        ? (NetworkService.wiredName || "Connected")
        : !NetworkService.wifiEnabled ? "Wi-Fi off"
        : NetworkService.connected ? (NetworkService.ssid + " · " + NetworkService.strength + "%")
        : "Not connected"

    function iconFor(strength) { return strength >= 50 ? "wifi" : "wifi-low"; }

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

    // ── 1. Top Connection Banner (Badge fill: Ethernet / Wi-Fi) ─
    MenuBanner {
        icon: root.topIcon
        title: root.topTitle
        subtitle: root.topDetail
    }

    // ── 2. Wi-Fi Toggle & Networks Card (or "Wi-Fi is off") ─────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SwitchRow {
            Layout.fillWidth: true
            label: "Wi-Fi"
            checked: NetworkService.wifiEnabled
            enabled: !NetworkService.busy
            onToggled: c => NetworkService.setWifiEnabled(c)
        }

        Rectangle {
            visible: !NetworkService.wifiEnabled
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        RowLayout {
            visible: !NetworkService.wifiEnabled
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.6)

            ThemedIcon { name: "wifi-off"; color: Theme.textDim; size: Theme.menuIconSize }
            StyledText { Layout.fillWidth: true; dim: true; text: "Wi-Fi is off" }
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
                : NetworkService.backend === "none" ? "No active Wi-Fi daemon detected (NetworkManager, iwd, or wpa_supplicant)"
                : "Backend: " + NetworkService.backendLabel
        }

        SectionHeader {
            visible: NetworkService.wifiEnabled
            text: "Networks"
            trailing: CircleIconButton {
                icon: "refresh"
                enabled: !NetworkService.scanning
                spinning: root.visible && NetworkService.scanning
                onClicked: NetworkService.scan()
            }
        }

        WifiConnectPrompt { visible: NetworkService.wifiEnabled && NetworkService.promptOpen }

        StyledText {
            visible: NetworkService.wifiEnabled && !NetworkService.promptOpen && NetworkService.lastError !== ""
            Layout.fillWidth: true; text: NetworkService.lastError
            color: Theme.urgent; wrapMode: Text.WordWrap; font.pixelSize: Theme.menuFontSizeSmall
        }

        Repeater {
            model: NetworkService.wifiEnabled ? root.shownNetworks : []

            delegate: MenuButton {
                required property var modelData
                readonly property bool isConnecting: NetworkService.connectingSsid === modelData.ssid

                Layout.fillWidth: true
                icon: root.iconFor(modelData.strength)
                text: modelData.ssid
                trailingText: isConnecting ? "Connecting…" : (modelData.strength + "%")
                trailingIcon: modelData.secure ? "lock" : ""
                highlighted: modelData.active
                enabled: !NetworkService.busy
                onClicked: if (!modelData.active) NetworkService.connect(modelData.ssid, modelData.secure)
            }
        }

        StyledText {
            visible: NetworkService.wifiEnabled && root.shownNetworks.length === 0
            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
            text: NetworkService.scanning ? "Scanning…" : "No networks found"
            dim: true
        }

        MenuButton {
            visible: NetworkService.wifiEnabled && !NetworkService.promptOpen
            Layout.fillWidth: true
            icon: "wifi"
            text: "Add new network…"
            enabled: !NetworkService.busy
            onClicked: NetworkService.openPrompt("", true)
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
