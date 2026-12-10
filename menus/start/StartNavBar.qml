import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Bottom navigation bar for StartMenu with sliding active pill & tactile hover feedback:
//   Left corner: Power button
//   Right side:  Dock > Theme > Display > Notification Center > Bluetooth > Sound > Wi-Fi > Main
MenuCard {
    id: root

    property string activeTab: "home"
    signal tabSelected(string tabId)
    signal powerRequested()

    readonly property var navItems: [
        { id: "dock",          icon: "dock",       badge: false },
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
            scale: pwrArea.pressed ? 0.88 : pwrArea.containsMouse ? 1.08 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.durFast } }
            Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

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

        // Right side: sliding active pill behind Theme > Display > Notifications > Bluetooth > Sound > Wi-Fi > Main
        Item {
            id: tabGroup

            property bool _pillReady: false
            readonly property int activeIndex: root.navItems.findIndex(it => it.id === root.activeTab)
            readonly property Item activeBtn: activeIndex >= 0 && activeIndex < navRep.count
                                              ? navRep.itemAt(activeIndex) : null

            implicitWidth: tabsRow.implicitWidth
            implicitHeight: tabsRow.implicitHeight
            Component.onCompleted: Qt.callLater(() => { if (tabGroup) tabGroup._pillReady = true; })

            Rectangle {
                visible: tabGroup.activeBtn !== null && tabGroup.activeBtn.width > 0
                x: tabGroup.activeBtn ? tabGroup.activeBtn.x : 0
                y: tabGroup.activeBtn ? tabGroup.activeBtn.y : 0
                width: tabGroup.activeBtn ? tabGroup.activeBtn.width : 0
                height: tabGroup.activeBtn ? tabGroup.activeBtn.height : 0
                radius: Theme.badgeRadius
                color: Theme.badgeFill

                Behavior on x {
                    enabled: tabGroup._pillReady && Theme.animEnabled
                    NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
                }
                Behavior on color { ColorAnimation { duration: Theme.durFast } }
            }

            Row {
                id: tabsRow
                spacing: Math.round(Theme.menuSpacing * 0.6)

                Repeater {
                    id: navRep
                    model: root.navItems

                    delegate: Rectangle {
                        id: navBtn
                        required property var modelData
                        readonly property bool selected: root.activeTab === modelData.id

                        width: Math.round(36 * Theme.fontScale)
                        height: width
                        radius: Theme.badgeRadius
                        color: !selected && navArea.containsMouse ? Theme.surfaceHover : "transparent"
                        scale: navArea.pressed ? 0.88 : navArea.containsMouse ? 1.08 : 1.0

                        Behavior on color { ColorAnimation { duration: Theme.durFast } }
                        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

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
    }
}
