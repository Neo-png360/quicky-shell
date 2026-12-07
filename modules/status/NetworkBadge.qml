import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Square network status icon (ethernet wins over Wi-Fi). Click → network menu.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    readonly property bool offline: !NetworkService.wifiEnabled || !NetworkService.connected

    square: true
    icon: NetworkService.wiredConnected ? "ethernet"
        : root.offline ? "wifi-off" : (NetworkService.strength ?? 0) < 40 ? "wifi-low" : "wifi"
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    LazyMenu {
        id: menu
        menuName: "network"
        screenName: root.screenName
        popup: Component {
            NetworkMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
