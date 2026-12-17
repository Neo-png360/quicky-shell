import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Compact 2x2 quick-toggle grid for StartHomePage: Wi-Fi/Ethernet, Bluetooth, Auto-Rotate & Keyboard.
GridLayout {
    id: root

    property string screenName: ""
    signal openNetwork()

    component QuickTile: Rectangle {
        id: tile
        property string icon: ""
        property string label: ""
        property string detail: ""
        property bool on: false
        signal clicked()

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Math.round(42 * Theme.fontScale)
        radius: Theme.menuRadius
        opacity: enabled ? 1.0 : 0.5
        color: on ? (tileArea.containsMouse ? Qt.lighter(Theme.badgeFill, 1.08) : Theme.badgeFill)
             : tileArea.containsMouse ? Theme.surfaceHover : Theme.cardBg
        border.width: Theme.thinBorderWidth
        border.color: on ? Theme.badgeFill : tileArea.containsMouse ? Theme.textFaint : Theme.border
        scale: tileArea.pressed ? 0.96 : tileArea.containsMouse ? 1.015 : 1.0

        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(Theme.menuPadding * 0.85)
            anchors.rightMargin: Math.round(Theme.menuPadding * 0.85)
            spacing: Math.round(Theme.menuSpacing * 0.7)

            ThemedIcon {
                name: tile.icon
                size: Theme.menuIconSize
                color: tile.on ? Theme.badgeFg : Theme.badgeFill
                scale: tileArea.containsMouse ? 1.1 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }
            }
            StyledText {
                text: tile.label
                color: tile.on ? Theme.badgeFg : Theme.text
                font.weight: Font.Bold
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: tile.detail
                color: tile.on ? Qt.alpha(Theme.badgeFg, 0.78) : Theme.textDim
                font.pixelSize: Theme.menuFontSizeSmall
                elide: Text.ElideRight
            }
        }
        MouseArea {
            id: tileArea
            anchors.fill: parent
            enabled: tile.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
    }

    Layout.fillWidth: true
    columns: 2
    columnSpacing: Theme.menuSpacing
    rowSpacing: Theme.menuSpacing

    QuickTile {
        enabled: NetworkService.wiredConnected || !NetworkService.busy
        icon: NetworkService.wiredConnected ? "ethernet"
            : NetworkService.wifiEnabled ? "wifi" : "wifi-off"
        label: NetworkService.wiredConnected ? "Ethernet" : "Wi-Fi"
        detail: NetworkService.wiredConnected ? (NetworkService.wiredName || "Connected")
              : !NetworkService.wifiEnabled ? "Off"
              : NetworkService.connected ? NetworkService.ssid : "On"
        on: NetworkService.wiredConnected || NetworkService.wifiEnabled
        onClicked: {
            if (NetworkService.wiredConnected)
                root.openNetwork();
            else
                NetworkService.toggleWifi();
        }
    }

    QuickTile {
        enabled: BluetoothService.available && !BluetoothService.blocked
        icon: BluetoothService.enabled ? "bluetooth" : "bluetooth-off"
        label: "Bluetooth"
        detail: !BluetoothService.available ? "Unavailable"
              : BluetoothService.blocked ? "Blocked"
              : !BluetoothService.enabled ? "Off"
              : BluetoothService.connected
                ? ((BluetoothService.connectedName || "Connected")
                   + (BluetoothService.connectedBatteryText !== "" ? " · " + BluetoothService.connectedBatteryText : ""))
                : "On"
        on: BluetoothService.available && !BluetoothService.blocked && BluetoothService.enabled
        onClicked: BluetoothService.toggle()
    }

    QuickTile {
        enabled: RotationService.available || RotationService.enabled
        icon: RotationService.enabled ? "rotate" : "rotate-lock"
        label: "Auto-Rotate"
        detail: RotationService.statusText
        on: RotationService.enabled
        onClicked: RotationService.toggle()
    }

    QuickTile {
        icon: "keyboard"
        label: "Keyboard"
        detail: KeyboardService.visible ? "On"
              : KeyboardService.backend === "none" ? "No wtype" : "Off"
        on: KeyboardService.visible
        onClicked: KeyboardService.toggle(root.screenName)
    }
}
