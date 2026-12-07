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

    CalendarMenu {
        id: menu
        menuName: "calendar"
        screenName: root.screenName
        anchorItem: root
        barWindow: root.barWindow
    }
}
