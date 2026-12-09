import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../services"
import "../../components"

// Notification Center page inside StartMenu (Bell sidebar tab): DND toggle, Clear All,
// and scrollable history of recent notifications styled with Badge fill headers.
ColumnLayout {
    id: root

    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Theme.menuSpacing

    MenuCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.7)

            ThemedIcon { name: "bell"; size: Theme.menuIconSize; color: Theme.badgeFill }
            StyledText {
                text: "Notification Center"
                font.pixelSize: Theme.menuFontSizeLarge
                font.weight: Font.Bold
                Layout.fillWidth: true
            }
            MenuButton {
                visible: NotificationService.history.length > 0
                Layout.fillWidth: false
                implicitHeight: Math.round(Theme.menuRowHeight * 0.8)
                text: "Clear all"
                danger: true
                onClicked: NotificationService.clearHistory()
            }
        }

        SwitchRow {
            label: "Do Not Disturb"
            description: "Silence popups while still logging notifications here"
            checked: NotificationService.dnd
            onToggled: c => NotificationService.dnd = c
        }
    }

    MenuCard {
        Layout.fillHeight: true

        StyledText {
            visible: NotificationService.history.length === 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "No notifications yet"
            dim: true
        }

        ListView {
            visible: NotificationService.history.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, Math.round(320 * Theme.fontScale))
            clip: true
            spacing: Math.round(Theme.menuSpacing * 0.75)
            boundsBehavior: Flickable.StopAtBounds
            model: NotificationService.history

            delegate: ClippingRectangle {
                id: item
                required property var modelData
                readonly property color hdrFill: modelData.critical ? Theme.urgent : Theme.badgeFill
                readonly property color hdrFg: modelData.critical ? Theme.contrastOn(Theme.urgent) : Theme.badgeFg

                width: ListView.view.width
                implicitHeight: itemCol.implicitHeight
                radius: Theme.badgeRadius
                color: Theme.surface

                ColumnLayout {
                    id: itemCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Math.round(24 * Theme.fontScale)
                        color: item.hdrFill

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.menuPadding * 0.65)
                            anchors.rightMargin: Math.round(Theme.menuPadding * 0.5)
                            spacing: 6

                            StyledText {
                                Layout.fillWidth: true
                                text: item.modelData.appName
                                color: item.hdrFg
                                font.pixelSize: Theme.menuFontSizeSmall
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                            }
                            StyledText {
                                text: item.modelData.timeText
                                color: Qt.alpha(item.hdrFg, 0.8)
                                font.pixelSize: Theme.menuFontSizeSmall
                            }
                            ThemedIcon {
                                name: "close"
                                size: Math.round(Theme.menuIconSize * 0.65)
                                color: item.hdrFg
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.removeHistory(item.modelData.id)
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: Math.round(Theme.menuPadding * 0.65)
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: item.modelData.summary
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: item.modelData.body
                            textFormat: Text.StyledText
                            dim: true
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            font.pixelSize: Theme.menuFontSizeSmall
                        }
                    }
                }
            }
        }
    }
}
