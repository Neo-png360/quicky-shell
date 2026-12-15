import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Simple 2-card Bluetooth page for StartMenu (mirroring StartNetworkPage):
//   Card 1: Big Bluetooth icon + toggle button + connection status pill
//   Card 2: Devices list with scan/refresh button (or off/unavailable state)
ColumnLayout {
    id: root

    property bool active: true
    readonly property var shownDevices: root.active && BluetoothService.enabled
        ? BluetoothService.devices.slice(0, 10) : []
    readonly property string statusText: !BluetoothService.available
        ? "No adapter (start bluetooth.service)"
        : BluetoothService.blocked ? "Blocked by rfkill"
        : !BluetoothService.enabled ? "Bluetooth is off"
        : BluetoothService.connected
          ? ("Connected · " + (BluetoothService.connectedName || "Device")
             + (BluetoothService.connectedBatteryText !== "" ? " · " + BluetoothService.connectedBatteryText : ""))
        : "Not connected"

    spacing: Theme.menuSpacing

    // ── Card 1: Big icon + toggle & status pills ────────────────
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
                    name: BluetoothService.enabled ? "bluetooth" : "bluetooth-off"
                    size: Math.round(36 * Theme.fontScale)
                    color: BluetoothService.enabled ? Theme.badgeFill : Theme.textDim
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.menuSpacing * 0.65)

                MenuButton {
                    Layout.fillWidth: true
                    icon: BluetoothService.enabled ? "bluetooth" : "bluetooth-off"
                    text: "Bluetooth"
                    trailingText: !BluetoothService.available ? "Unavailable"
                                : BluetoothService.blocked ? "Blocked"
                                : !BluetoothService.enabled ? "Off"
                                : BluetoothService.connected ? (BluetoothService.connectedName || "Connected") : "On"
                    highlighted: BluetoothService.enabled
                    enabled: BluetoothService.available && !BluetoothService.blocked
                    onClicked: BluetoothService.toggle()
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Theme.menuRowHeight
                    radius: Theme.badgeRadius
                    color: BluetoothService.connected ? Theme.badgeFill : Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.menuPadding * 0.8
                        anchors.rightMargin: Theme.menuPadding * 0.8
                        spacing: Theme.menuSpacing

                        ThemedIcon {
                            name: BluetoothService.connected ? "bluetooth" : "bluetooth-off"
                            size: Theme.menuIconSize
                            color: BluetoothService.connected ? Theme.badgeFg : Theme.textDim
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: root.statusText
                            color: BluetoothService.connected ? Theme.badgeFg : Theme.textDim
                            font.pixelSize: Theme.menuFontSizeSmall
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }

    // ── Card 2: Devices list (or off state) ─────────────────────
    MenuCard {
        Layout.fillHeight: true

        RowLayout {
            Layout.fillWidth: true

            SectionHeader {
                Layout.fillWidth: true
                text: "Devices"
                showLine: false
            }

            CircleIconButton {
                visible: BluetoothService.enabled
                icon: "refresh"
                enabled: BluetoothService.enabled && BluetoothService.busyAddress === ""
                spinning: root.active && BluetoothService.discovering
                onClicked: BluetoothService.toggleScan()
            }
        }

        StyledText {
            visible: !BluetoothService.enabled
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: !BluetoothService.available ? "No Bluetooth adapter found"
                : BluetoothService.blocked ? "Bluetooth is blocked by rfkill"
                : "Bluetooth is off"
            dim: true
        }

        StyledText {
            visible: BluetoothService.available && !BluetoothService.blocked && !BluetoothService.enabled
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Click Bluetooth above to turn it on"
            dim: true
            font.pixelSize: Theme.menuFontSizeSmall
        }

        ListView {
            id: btList
            visible: root.shownDevices.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, Math.round(220 * Theme.fontScale))
            clip: true
            spacing: Math.round(Theme.menuSpacing * 0.5)
            boundsBehavior: Flickable.StopAtBounds
            model: root.shownDevices

            delegate: RowLayout {
                required property var modelData
                width: btList.width
                spacing: Math.round(Theme.menuSpacing * 0.4)

                MenuButton {
                    Layout.fillWidth: true
                    icon: "bluetooth"
                    text: modelData.name
                    trailingText: BluetoothService.stateText(modelData)
                    highlighted: modelData.connected
                    enabled: BluetoothService.busyAddress === ""
                    onClicked: BluetoothService.toggleDevice(modelData)
                }

                CircleIconButton {
                    visible: !!modelData.paired
                    icon: "close"
                    enabled: BluetoothService.busyAddress === ""
                    onClicked: BluetoothService.forgetDevice(modelData)
                }
            }
        }

        StyledText {
            visible: BluetoothService.enabled && root.shownDevices.length === 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: BluetoothService.discovering ? "Searching…" : "No devices found"
            dim: true
        }
    }
}
