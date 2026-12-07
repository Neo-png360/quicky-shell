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
        if (on)
            BluetoothService.scan();
        else
            BluetoothService.stopScan();
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    SwitchRow {
        Layout.fillWidth: true
        label: "Bluetooth"
        checked: BluetoothService.enabled
        enabled: BluetoothService.available && !BluetoothService.blocked
        onToggled: c => BluetoothService.setEnabled(c)
    }

    // ── Status line ─────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        ThemedIcon {
            name: BluetoothService.enabled ? "bluetooth" : "bluetooth-off"
            color: BluetoothService.connected ? Theme.accent : Theme.textDim
            size: Theme.menuIconSize
        }
        StyledText {
            Layout.fillWidth: true
            dim: true
            wrapMode: Text.WordWrap
            text: !BluetoothService.available ? "No Bluetooth adapter — is bluetooth.service running?"
                : BluetoothService.blocked ? "Blocked by rfkill (airplane mode?)"
                : !BluetoothService.enabled ? "Bluetooth is off"
                : BluetoothService.connected ? "Connected to " + BluetoothService.connectedName
                : "Not connected"
        }
    }

    // ── "Devices" header with scan button ───────────────────────
    RowLayout {
        visible: BluetoothService.enabled
        Layout.fillWidth: true

        SectionHeader {
            Layout.fillWidth: true
            text: "Devices"
            showLine: false
        }

        Rectangle {
            implicitWidth: Theme.menuIconSize + 6
            implicitHeight: implicitWidth
            radius: Theme.badgeRadius
            color: scanMouse.containsMouse ? Theme.surfaceHover : "transparent"

            ThemedIcon {
                anchors.centerIn: parent
                name: "refresh"
                size: Math.round(Theme.menuIconSize * 0.8)
                color: scanMouse.containsMouse ? Theme.text : Theme.textDim

                RotationAnimation on rotation {
                    running: root.visible && BluetoothService.discovering && Theme.animEnabled
                    from: 0
                    to: 360
                    duration: Theme.durSlow * 3
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                }
            }

            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: BluetoothService.scan()
            }
        }
    }

    Rectangle {
        visible: BluetoothService.enabled
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.border
    }

    // ── Devices (max 10) ────────────────────────────────────────
    Repeater {
        model: root.shownDevices

        delegate: MenuButton {
            required property var modelData

            Layout.fillWidth: true
            icon: "bluetooth"
            text: modelData.name
            trailingText: BluetoothService.stateText(modelData)
            highlighted: modelData.connected
            onClicked: BluetoothService.toggleDevice(modelData)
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
