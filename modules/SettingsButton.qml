import QtQuick
import "../services"
import "../components"
import "../menus"

// Left-most island: square gear button that opens the settings menu.
IslandContainer {
    id: root

    square: true

    PillBadge {
        id: btn
        icon: "settings"
        square: true
        fill: menu.isOpen ? Theme.accent : Theme.badgeFill
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                menu.toggle();
        }
    }

    LazyMenu {
        id: menu
        menuName: "settings"
        screenName: root.screenName
        popup: Component {
            SettingsMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: btn
                barWindow: root.barWindow
                align: Qt.AlignLeft          // flush with the top-left corner, not centered on the gear
            }
        }
    }
}
