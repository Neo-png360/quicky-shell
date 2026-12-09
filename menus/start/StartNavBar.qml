import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Bottom navigation bar for StartMenu:
//   Left corner: Power button
//   Right side:  Theme > Display > Notification Center > Bluetooth > Sound > Wi-Fi > Main
MenuCard {
    id: root

    property string activeTab: "home"
    signal tabSelected(string tabId)
    signal powerRequested()

    readonly property var navItems: [
        { id: "theme",         icon: "paintbrush", badge: false },
        { id: "display",       icon: "monitor",    badge: false },
        { id: "notifications", icon: "bell",       badge: NotificationService.history.length > 0 },
        { id: "bluetooth",     icon: "bluetooth",  badge: false },
        { id: "sound",         icon: "speaker",    badge: false },
        { id: "wifi",          icon: "wifi",       badge: false },
        { id: "home",          icon: "dashboard",  badge: false }
    ]

    Layout.fillWidth: true
    pad: Math.round(Theme.menuPadding * 0.45)
    spacing: 0

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        // Left corner: Power button
        Rectangle {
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

        Item { Layout.fillWidth: true }

        // Right side: Theme > Notifications > Bluetooth > Sound > Wi-Fi > Main
        Repeater {
            model: root.navItems

            delegate: Rectangle {
                id: navBtn
                required property var modelData
                readonly property bool selected: root.activeTab === modelData.id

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
                    onClicked: root.tabSelected(navBtn.modelData.id)
                }
            }
        }
    }
}
