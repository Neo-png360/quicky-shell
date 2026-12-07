import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Laptop battery icon + charge %. Urgent-colored at <= 15 % while discharging.
// Click → battery menu. Hidden when there is no laptop battery (desktops) or no UPower.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: BatteryService.available   // SystemStatusGroup collapses the slot

    icon: BatteryService.icon
    text: Math.round(BatteryService.percent) + "%"
    fill: menu.isOpen ? Theme.accent : BatteryService.low ? Theme.urgent : Theme.badgeFill
    minWidth: Theme.iconSize + root.contentSpacing + Math.ceil(widest.advanceWidth) + root.hPadding * 2

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    TextMetrics {
        id: widest
        text: "100%"
        font.family: Theme.fontFamily
        font.pixelSize: root.fontSize
        font.weight: Theme.fontWeight
    }

    LazyMenu {
        id: menu
        menuName: "battery"
        screenName: root.screenName
        popup: Component {
            BatteryMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
