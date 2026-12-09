import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../services"
import "../components"

// Single notification card with Badge fill top header bar over the frosted body.
ClippingRectangle {
    id: card

    property var notification: null
    readonly property int timeout: NotificationService.timeoutMs(card.notification)
    readonly property string iconSource: NotificationService.iconSource(card.notification)
    readonly property bool critical: card.timeout === 0
    readonly property color headerFill: card.critical ? Theme.urgent : Theme.badgeFill
    readonly property color headerFg: card.critical ? Theme.contrastOn(Theme.urgent) : Theme.badgeFg
    readonly property var buttons: Array.from(card.notification?.actions ?? [])
                                       .filter(a => a.identifier !== "default" && a.text !== "")
    property real remaining: 1
    property real enterProgress: 0

    function defaultAction() {
        const def = Array.from(card.notification?.actions ?? []).find(a => a.identifier === "default");
        if (def) def.invoke();
        else NotificationService.dismiss(card.notification);
    }

    implicitHeight: Math.max(Theme.notifMinHeight, layout.implicitHeight)
    radius: Theme.notifRadius
    color: Theme.menuBg
    border.width: Math.max(1, Theme.thinBorderWidth)
    border.color: card.critical ? Theme.urgent : Theme.menuBorder
    opacity: enterProgress
    scale: 0.96 + 0.04 * enterProgress
    layer.enabled: enterProgress > 0 && enterProgress < 1
    transform: Translate { y: (1 - card.enterProgress) * -8 }
    Component.onCompleted: card.enterProgress = 1

    Behavior on enterProgress { NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing } }
    FrostSheen { strength: Theme.menuFrostStrength }

    NumberAnimation on remaining {
        id: countdown
        running: card.timeout > 0
        paused: running && hover.containsMouse
        from: 1; to: 0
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

    ColumnLayout {
        id: layout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0

        // ── Badge fill header bar (matches bar badges & Calendar banner) ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.round(Theme.menuRowHeight * 0.85)
            color: card.headerFill

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.menuPadding
                anchors.rightMargin: Math.round(Theme.menuPadding * 0.7)
                spacing: Math.round(Theme.menuSpacing * 0.6)

                ThemedIcon { name: "bell"; size: Math.round(Theme.menuIconSize * 0.78); color: card.headerFg }
                StyledText {
                    Layout.fillWidth: true
                    text: card.notification?.appName || "Notification"
                    color: card.headerFg
                    elide: Text.ElideRight
                    font.pixelSize: Theme.menuFontSizeSmall
                    font.weight: Font.Bold
                }
                Rectangle {
                    implicitWidth: Math.round(Theme.menuIconSize * 1.1)
                    implicitHeight: implicitWidth
                    radius: implicitHeight / 2
                    color: closeMouse.containsMouse ? Qt.alpha(card.headerFg, 0.18) : "transparent"

                    ThemedIcon {
                        anchors.centerIn: parent
                        name: "close"
                        size: Math.round(Theme.menuIconSize * 0.68)
                        color: card.headerFg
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
        }

        // ── Frosted body ────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Math.round(Theme.menuPadding * 0.85)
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
                spacing: 3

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
    }

    Rectangle {
        visible: card.timeout > 0
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: parent.width * card.remaining
        height: 2
        color: card.headerFill
        opacity: 0.75
    }
}
