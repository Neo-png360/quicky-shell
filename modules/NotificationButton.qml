import QtQuick
import "../services"
import "../components"
import "../menus"

// Right-most island: square notification bell button opening NotificationMenu (right-click toggles DND).
IslandContainer {
    id: root

    square: true

    PillBadge {
        id: btn
        icon: "bell"
        square: true
        fill: menu.isOpen ? Theme.accent : Theme.badgeFill
        opacity: NotificationService.dnd && !menu.isOpen ? 0.65 : 1.0
        onClicked: event => {
            if (event.button === Qt.RightButton)
                NotificationService.dnd = !NotificationService.dnd;
            else if (event.button === Qt.LeftButton)
                menu.toggle();
        }

        Rectangle {
            visible: NotificationService.history.length > 0 && !menu.isOpen
            parent: btn
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Math.max(2, Math.round(Theme.badgeHeight * 0.1))
            width: Math.max(5, Math.round(Theme.badgeHeight * 0.22))
            height: width
            radius: width / 2
            color: NotificationService.dnd ? Theme.textDim : Theme.urgent
        }
    }

    LazyMenu {
        id: menu
        menuName: "notifications"
        screenName: root.screenName
        popup: Component {
            NotificationMenu {
                menuName: menu.menuName
                screenName: root.screenName
                anchorItem: btn
                barWindow: root.barWindow
                align: Qt.AlignRight
            }
        }
    }
}
