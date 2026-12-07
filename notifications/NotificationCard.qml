import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// One notification: icon, app name, summary, body, action buttons, close button.
// Times out after NotificationService.timeoutMs (paused while hovered); critical ones stay
// and get an urgent border. Click the card = default action (or dismiss).
Rectangle {
    id: card

    property var notification: null
    readonly property int timeout: NotificationService.timeoutMs(card.notification)
    readonly property string iconSource: NotificationService.iconSource(card.notification)
    readonly property bool critical: card.timeout === 0
    readonly property var buttons: Array.from(card.notification?.actions ?? [])
                                       .filter(a => a.identifier !== "default" && a.text !== "")
    property real remaining: 1                     // 1 → 0 while the timer runs

    function defaultAction() {
        const def = Array.from(card.notification?.actions ?? []).find(a => a.identifier === "default");
        if (def)
            def.invoke();
        else
            NotificationService.dismiss(card.notification);
    }

    // Own radius + minimum height: a rounded rectangle, never a pill (even for one-liners).
    property real enterProgress: 0
    implicitHeight: Math.max(Theme.notifMinHeight, content.implicitHeight + Theme.menuPadding * 2)
    radius: Theme.notifRadius
    color: Theme.menuBg
    border.width: Math.max(1, Theme.thinBorderWidth)
    border.color: card.critical ? Theme.urgent : Theme.menuBorder
    opacity: enterProgress
    scale: 0.96 + 0.04 * enterProgress
    layer.enabled: enterProgress > 0 && enterProgress < 1
    transform: Translate { y: (1 - card.enterProgress) * -8 }
    Component.onCompleted: card.enterProgress = 1

    Behavior on enterProgress {
        NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
    }

    // Countdown (paused while the pointer is over the card).
    NumberAnimation on remaining {
        id: countdown
        running: card.timeout > 0
        paused: running && hover.containsMouse
        from: 1
        to: 0
        duration: Math.max(1, card.timeout)
        onFinished: NotificationService.expire(card.notification)
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.defaultAction()
    }

    RowLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Theme.menuPadding
        anchors.rightMargin: Theme.menuPadding
        spacing: Theme.menuSpacing

        Image {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: Math.round(Theme.menuIconSize * 2)
            Layout.preferredHeight: Layout.preferredWidth
            visible: ConfigService.options.notifShowIcons && card.iconSource !== "" && status !== Image.Error
            source: ConfigService.options.notifShowIcons ? card.iconSource : ""
            sourceSize.width: Layout.preferredWidth * 2
            sourceSize.height: Layout.preferredHeight * 2
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: card.notification?.appName || "Notification"
                    dim: true
                    elide: Text.ElideRight
                    font.pixelSize: Theme.menuFontSizeSmall
                }

                // Close (×)
                Rectangle {
                    implicitWidth: Math.round(Theme.menuIconSize * 1.1)
                    implicitHeight: implicitWidth
                    radius: Theme.badgeRadius
                    color: closeMouse.containsMouse ? Theme.surfaceHover : "transparent"

                    ThemedIcon {
                        anchors.centerIn: parent
                        name: "close"
                        size: Math.round(Theme.menuIconSize * 0.7)
                        color: closeMouse.containsMouse ? Theme.text : Theme.textDim
                    }
                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotificationService.dismiss(card.notification)
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.notification?.summary ?? ""
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: card.notification?.body ?? ""
                textFormat: Text.StyledText
                dim: true
                wrapMode: Text.WordWrap
                maximumLineCount: 5
                elide: Text.ElideRight
                font.pixelSize: Theme.menuFontSizeSmall
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 4
                visible: card.buttons.length > 0
                spacing: 6

                Repeater {
                    model: card.buttons

                    delegate: Rectangle {
                        required property var modelData
                        implicitWidth: label.implicitWidth + Theme.menuPadding
                        implicitHeight: Math.round(Theme.menuRowHeight * 0.8)
                        radius: Theme.badgeRadius
                        color: actionMouse.containsMouse ? Theme.badgeHover : Theme.badgeFill

                        StyledText {
                            id: label
                            anchors.centerIn: parent
                            text: modelData.text
                            color: Theme.badgeFg
                            font.weight: Font.Bold
                            font.pixelSize: Theme.menuFontSizeSmall
                        }
                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.invoke()
                        }
                    }
                }
            }
        }
    }

    // Time-left bar along the bottom edge.
    Rectangle {
        visible: card.timeout > 0
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: Math.max(card.radius / 2, 4)
        anchors.bottomMargin: 1
        width: (parent.width - card.radius) * card.remaining
        height: 2
        radius: 1
        color: Theme.badgeFill
        opacity: 0.6
    }
}
