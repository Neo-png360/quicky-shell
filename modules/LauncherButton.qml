import QtQuick
import "../services"
import "../components"
import "../menus"

// Center island: app launcher button. Click → searchable app list (LauncherMenu).
// Keybind: `qs -c quicky ipc call bar toggleMenu launcher`.
IslandContainer {
    id: root

    square: true

    PillBadge {
        id: btn
        icon: "apps"
        square: true
        fill: menu.isOpen ? Theme.accent : Theme.badgeFill
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                menu.toggle();
        }
    }

    LazyMenu {
        id: menu
        menuName: "launcher"
        screenName: root.screenName
        popup: Component {
            LauncherMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: btn
                barWindow: root.barWindow
            }
        }
    }
}
