import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Square Bluetooth status icon. Left click → Bluetooth menu, right click → power on/off.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    readonly property string batteryText: BluetoothService.enabled ? BluetoothService.connectedBatteryText : ""

    square: batteryText === ""
    icon: BluetoothService.enabled ? "bluetooth" : "bluetooth-off"
    text: batteryText
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
        else if (event.button === Qt.RightButton)
            BluetoothService.toggle();
    }

    LazyMenu {
        id: menu
        menuName: "bluetooth"
        screenName: root.screenName
        popup: Component {
            BluetoothMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
