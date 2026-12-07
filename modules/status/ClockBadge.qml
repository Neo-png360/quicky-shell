import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Clock + date (ConfigService.options.clockFormat). Click → calendar menu.
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    text: TimeService.format(ConfigService.options.clockFormat)
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    LazyMenu {
        id: menu
        menuName: "calendar"
        screenName: root.screenName
        popup: Component {
            CalendarMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
