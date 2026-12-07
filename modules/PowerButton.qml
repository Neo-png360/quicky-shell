import QtQuick
import "../services"
import "../components"
import "../menus"

// Right-most island: square power button that opens the power menu.
IslandContainer {
    id: root

    square: true

    PillBadge {
        id: btn
        icon: "power"
        square: true
        fill: menu.isOpen ? Theme.accent : Theme.badgeFill
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                menu.toggle();
        }
    }

    LazyMenu {
        id: menu
        menuName: "power"
        screenName: root.screenName
        popup: Component {
            PowerMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: btn
                barWindow: root.barWindow
                align: Qt.AlignRight         // flush with the top-right corner
            }
        }
    }
}
