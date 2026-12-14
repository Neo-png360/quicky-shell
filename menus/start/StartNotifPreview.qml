import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Taller Notification Center card on StartHomePage; clicking jumps straight to the Bell tab.
Rectangle {
    id: root

    signal clicked()

    readonly property var latest: NotificationService.history.length > 0 ? NotificationService.history[0] : null
    readonly property int total: NotificationService.history.length

    Layout.fillWidth: true
    implicitHeight: Math.max(Math.round(108 * Theme.fontScale), body.implicitHeight + Theme.menuPadding * 2.1)
    radius: Theme.menuRadius
    color: area.containsMouse ? Theme.surfaceHover : Theme.cardBg
    border.width: Theme.thinBorderWidth
    border.color: area.containsMouse ? Theme.textFaint : Theme.border
    scale: area.pressed ? 0.985 : area.containsMouse ? 1.008 : 1.0

    Behavior on color { ColorAnimation { duration: Theme.durFast } }
    Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
    Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Math.round(Theme.menuPadding * 1.05)
        anchors.rightMargin: Math.round(Theme.menuPadding * 1.05)
        spacing: Math.round(Theme.menuSpacing * 0.8)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.7)

            ThemedIcon { name: "bell"; size: Theme.menuIconSize; color: Theme.badgeFill }
            StyledText { text: "Notification Center"; font.weight: Font.Bold }
            Rectangle {
                implicitWidth: cntTxt.implicitWidth + Math.round(14 * Theme.fontScale)
                implicitHeight: Math.round(20 * Theme.fontScale)
                radius: implicitHeight / 2
                color: root.total > 0 ? Theme.badgeFill : Theme.surface

                Behavior on color { ColorAnimation { duration: Theme.durFast } }

                StyledText {
                    id: cntTxt
                    anchors.centerIn: parent
                    text: root.total === 0 ? "Empty"
                        : root.total + (root.total === 1 ? " notification" : " notifications")
                    color: root.total > 0 ? Theme.badgeFg : Theme.textDim
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
            Item { Layout.fillWidth: true }
            ThemedIcon {
                name: "chevron-right"
                size: Theme.menuIconSize
                color: area.containsMouse ? Theme.text : Theme.textDim
                transform: Translate {
                    x: area.containsMouse ? 3 : 0
                    Behavior on x { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.round(48 * Theme.fontScale)
            radius: Theme.badgeRadius
            color: Theme.surface

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(Theme.menuPadding * 0.8)
                anchors.rightMargin: Math.round(Theme.menuPadding * 0.8)
                spacing: Math.round(Theme.menuSpacing * 0.7)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: root.latest ? (root.latest.summary || root.latest.appName) : "All caught up"
                        dim: !root.latest
                        elide: Text.ElideRight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: root.latest
                            ? (root.latest.body !== "" ? NotificationService.formatBody(root.latest.body) : root.latest.appName)
                            : "Click to open notification history"
                        textFormat: root.latest && root.latest.body !== "" ? Text.StyledText : Text.PlainText
                        dim: true
                        font.pixelSize: Theme.menuFontSizeSmall
                        elide: Text.ElideRight
                    }
                }
                StyledText {
                    visible: root.latest !== null
                    text: root.latest ? root.latest.timeText : ""
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
