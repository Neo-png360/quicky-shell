import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Notification Center page inside StartMenu (Bell nav tab): DND toggle, Clear All,
// and scrollable history styled with the same 2-card notification layout.
ColumnLayout {
    id: root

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

            delegate: Rectangle {
                id: item
                required property var modelData
                readonly property color hdrFill: modelData.critical ? Theme.urgent : Theme.badgeFill
                readonly property color hdrFg: modelData.critical ? Theme.contrastOn(Theme.urgent) : Theme.badgeFg
                readonly property real pad: Math.round(Theme.menuPadding * 0.45)

                width: ListView.view ? ListView.view.width : 0
                implicitHeight: itemCol.implicitHeight + pad * 2
                radius: Theme.badgeRadius
                color: Theme.menuBg
                border.width: Theme.thinBorderWidth
                border.color: Theme.border

                ColumnLayout {
                    id: itemCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: item.pad
                    spacing: Math.round(Theme.menuSpacing * 0.45)

                    // Top inset pill: program icon + Source + time + close
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Math.round(26 * Theme.fontScale)
                        radius: Math.max(5, Theme.badgeRadius - 3)
                        color: item.hdrFill

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.menuPadding * 0.5)
                            anchors.rightMargin: Math.round(Theme.menuPadding * 0.3)
                            spacing: 6

                            Item {
                                id: histIconBox
                                implicitWidth: Math.round(Theme.menuIconSize * 0.95)
                                implicitHeight: implicitWidth

                                Image {
                                    id: histImg
                                    anchors.fill: parent
                                    visible: ConfigService.options.notifShowIcons && item.modelData.iconSource !== "" && status === Image.Ready
                                    source: ConfigService.options.notifShowIcons ? item.modelData.iconSource : ""
                                    sourceSize: Qt.size(histIconBox.implicitWidth * 2, histIconBox.implicitHeight * 2)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true; cache: false
                                }
                                ThemedIcon {
                                    anchors.centerIn: parent
                                    visible: !histImg.visible
                                    name: "bell"
                                    size: Math.round(Theme.menuIconSize * 0.75)
                                    color: item.hdrFg
                                }
                            }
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
                            Item {
                                implicitWidth: Math.round(22 * Theme.fontScale)
                                implicitHeight: implicitWidth

                                ThemedIcon {
                                    anchors.centerIn: parent
                                    name: "close"
                                    size: Math.round(Theme.menuIconSize * 0.65)
                                    color: item.hdrFg
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.removeHistory(item.modelData.id)
                                }
                            }
                        }
                    }

                    // Bottom inset card: TEXT
                    MenuCard {
                        pad: Math.round(Theme.menuPadding * 0.55)
                        spacing: 2
                        radius: Math.max(5, Theme.badgeRadius - 3)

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
                            visible: item.modelData.body !== ""
                            text: NotificationService.formatBody(item.modelData.body)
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
