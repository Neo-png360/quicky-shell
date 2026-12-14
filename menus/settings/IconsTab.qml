import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// One selectable card per icon pack inside a MenuCard, previewing EVERY icon (Theme.iconNames).
ColumnLayout {
    id: tab

    readonly property var previewIcons: Theme.iconNames

    spacing: Theme.menuSpacing

    MenuCard {
        SectionHeader {
            text: "Icon pack"
        }

        Repeater {
            model: Theme.iconPacks

            delegate: Rectangle {
                id: card

                required property string modelData
                readonly property bool active: Theme.iconPack === modelData
                readonly property color fg: active ? Theme.badgeFg : Theme.text

                Layout.fillWidth: true
                implicitHeight: content.implicitHeight + Math.round(Theme.menuPadding * 1.4)
                Layout.preferredHeight: implicitHeight
                radius: Theme.badgeRadius
                color: active ? (cardMouse.containsMouse ? Qt.lighter(Theme.badgeFill, 1.1) : Theme.badgeFill)
                     : cardMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                scale: cardMouse.pressed ? 0.98 : 1.0

                Behavior on color {
                    ColorAnimation { duration: Theme.durFast }
                }
                Behavior on scale {
                    NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
                }

                ColumnLayout {
                    id: content
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Math.round(Theme.menuPadding * 0.8)
                    anchors.rightMargin: Math.round(Theme.menuPadding * 0.8)
                    spacing: Math.round(Theme.menuSpacing * 0.7)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.menuSpacing

                        StyledText {
                            text: card.modelData
                            color: card.fg
                            font.weight: Theme.fontWeight
                            Layout.fillWidth: true
                        }
                        ThemedIcon {
                            visible: card.active
                            name: "check"
                            color: card.fg
                            size: Theme.menuIconSize
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.menuSpacing * 1.1)

                        Repeater {
                            model: tab.previewIcons

                            delegate: ThemedIcon {
                                required property string modelData
                                name: modelData
                                pack: card.modelData
                                color: card.fg
                                size: Theme.menuIconSize
                                asyncLoad: true
                                cachePixmap: false
                            }
                        }
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ConfigService.set("iconPack", card.modelData)
                }
            }
        }

        StyledText {
            dim: true
            text: Theme.iconNames.length + " icons per pack. Add a pack: copy assets/icons/default to a new "
                  + "folder and list it in Theme.iconPacks."
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }
    }
}
