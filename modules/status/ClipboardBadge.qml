import QtQuick
import "../../services"
import "../../components"
import "../../menus"

// Square clipboard history icon. Click → RAM-only clipboard manager (text + images).
PillBadge {
    id: root

    // ── Status badge contract (set by SystemStatusGroup) ────────
    property string screenName: ""
    property var barWindow: null
    property bool shown: true

    square: true
    icon: "clipboard"
    fill: menu.isOpen ? Theme.accent : Theme.badgeFill

    onClicked: event => {
        if (event.button === Qt.LeftButton)
            menu.toggle();
    }

    // Touch ClipboardService on bar startup so wl-paste watches immediately while the popup stays lazy.
    Component.onCompleted: void ClipboardService.available

    LazyMenu {
        id: menu
        menuName: "clipboard"
        screenName: root.screenName
        popup: Component {
            ClipboardMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: root
                barWindow: root.barWindow
            }
        }
    }
}
