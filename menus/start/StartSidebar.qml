import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Narrow left icon sidebar for StartMenu: Dashboard, Network, Sound, Notifications, and Power.
MenuCard {
    id: root

    property int activeTab: 0
    signal tabSelected(int index)
    signal powerRequested()

    readonly property var navItems: [
        { icon: "dashboard", badge: false },
        { icon: "wifi", badge: false },
        { icon: "speaker", badge: false },
        { icon: "bell", badge: NotificationService.history.length > 0 }
    ]

    Layout.fillWidth: false
    Layout.fillHeight: true
    Layout.preferredWidth: Math.round(50 * Theme.fontScale)
    pad: Math.round(Theme.menuPadding * 0.45)
    spacing: Math.round(Theme.menuSpacing * 0.6)

    Repeater {
        model: root.navItems

        delegate: Rectangle {
            id: navBtn
            required property var modelData
            required property int index
            readonly property bool selected: root.activeTab === index

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(36 * Theme.fontScale)
            implicitHeight: implicitWidth
            radius: Theme.badgeRadius
            color: selected ? Theme.badgeFill
                 : navArea.containsMouse ? Theme.surfaceHover : "transparent"
            scale: navArea.pressed ? 0.92 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

            ThemedIcon {
                anchors.centerIn: parent
                name: navBtn.modelData.icon
                size: Theme.menuIconSize
                color: navBtn.selected ? Theme.badgeFg : Theme.text
            }

            // Small unread indicator dot on the Notification Center bell.
            Rectangle {
                visible: navBtn.modelData.badge && !navBtn.selected
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 5
                width: 6
                height: 6
                radius: 3
                color: Theme.badgeFill
            }

            MouseArea {
                id: navArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.tabSelected(navBtn.index)
            }
        }
    }

    Item { Layout.fillHeight: true }

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: Math.round(36 * Theme.fontScale)
        implicitHeight: implicitWidth
        radius: Theme.badgeRadius
        color: pwrArea.containsMouse ? Theme.urgent : "transparent"
        scale: pwrArea.pressed ? 0.92 : 1.0

        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

        ThemedIcon {
            anchors.centerIn: parent
            name: "power"
            size: Theme.menuIconSize
            color: pwrArea.containsMouse ? Theme.contrastOn(Theme.urgent) : Theme.text
        }

        MouseArea {
            id: pwrArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.powerRequested()
        }
    }
}
