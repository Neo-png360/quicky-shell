import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Bluetooth panel backed by BluetoothService: power switch, status, devices, scan.
// Click a device to connect / disconnect; an unpaired one is paired, trusted and connected.
DropdownPopup {
    id: root

    property bool _holding: false
    readonly property var shownDevices: (root.isOpen || root.visible) ? BluetoothService.devices.slice(0, 10) : []

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        BluetoothService.setMenuOpen(on);
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    readonly property string statusText: !BluetoothService.available ? "No Bluetooth adapter"
        : BluetoothService.blocked ? "Blocked by rfkill"
        : !BluetoothService.enabled ? "Bluetooth is off"
        : BluetoothService.connected ? ("Connected · " + (BluetoothService.connectedName || "Device"))
        : "Not connected"

    // ── 1. Top Bluetooth Banner (Badge fill) ────────────────────
    MenuBanner {
        icon: BluetoothService.enabled ? "bluetooth" : "bluetooth-off"
        title: "Bluetooth"
        subtitle: root.statusText
        valueText: BluetoothService.enabled ? BluetoothService.connectedBatteryText : ""
    }

    // ── 2. Power & Devices Card ─────────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SwitchRow {
            Layout.fillWidth: true
            label: "Bluetooth"
            checked: BluetoothService.enabled
            enabled: BluetoothService.available && !BluetoothService.blocked
            onToggled: c => BluetoothService.setEnabled(c)
        }

        Rectangle {
            visible: !BluetoothService.enabled
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.border
        }

        RowLayout {
            visible: !BluetoothService.enabled
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.6)

            ThemedIcon {
                name: "bluetooth-off"
                color: Theme.textDim
                size: Theme.menuIconSize
            }
            StyledText {
                Layout.fillWidth: true
                dim: true
                wrapMode: Text.WordWrap
                text: !BluetoothService.available ? "No Bluetooth adapter — is bluetooth.service running?"
                    : BluetoothService.blocked ? "Blocked by rfkill (airplane mode?)"
                    : "Bluetooth is off"
            }
        }

        SectionHeader {
            visible: BluetoothService.enabled
            text: "Devices"
            trailing: CircleIconButton {
                icon: "refresh"
                enabled: BluetoothService.enabled && BluetoothService.busyAddress === ""
                spinning: root.visible && BluetoothService.discovering
                onClicked: BluetoothService.toggleScan()
            }
        }

        Repeater {
            model: BluetoothService.enabled ? root.shownDevices : []

            delegate: RowLayout {
                required property var modelData

                Layout.fillWidth: true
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
