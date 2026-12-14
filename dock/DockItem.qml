import QtQuick
import "../services"
import "../components"

// Single rounded square app tile inside the bottom App Dock, with hover lift and name tooltip.
Item {
    id: root

    property var entry: null
    property int tileSize: DockService.tileSize
    property bool windowVisible: true

    readonly property string iconSource: AppService.iconSource(root.entry)
    readonly property int iconPx: Math.round(tileSize * 0.62)
    readonly property bool hovered: area.containsMouse

    implicitWidth: tileSize
    implicitHeight: tileSize
    width: tileSize
    height: tileSize
    z: hovered ? 10 : 1

    Rectangle {
        id: tip
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: card.top
        anchors.bottomMargin: Math.round(13 * Theme.fontScale)
        implicitWidth: Math.min(Math.round(180 * Theme.fontScale), tipText.implicitWidth + Math.round(14 * Theme.fontScale))
        implicitHeight: tipText.implicitHeight + Math.round(6 * Theme.fontScale)
        radius: Math.max(6, Theme.badgeRadius - 2)
        color: Theme.menuBg
        border.width: Theme.thinBorderWidth
        border.color: Theme.menuBorder
        opacity: root.hovered && tipText.text !== "" ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity { enabled: Theme.animEnabled; NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

        StyledText {
            id: tipText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, Math.round(166 * Theme.fontScale))
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.entry?.name ?? ""
            font.pixelSize: Theme.menuFontSizeSmall
            font.weight: Font.Bold
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: root.tileSize
        height: root.tileSize
        radius: Math.max(8, Theme.badgeRadius)
        color: root.hovered ? Theme.surfaceHover : Theme.cardBg
        border.width: Theme.thinBorderWidth
        border.color: root.hovered ? Theme.badgeFill : Theme.border
        scale: area.pressed ? 0.90 : root.hovered ? 1.09 : 1.0
        transform: Translate {
            y: area.pressed ? 0 : root.hovered ? -Math.round(4 * Theme.fontScale) : 0
            Behavior on y { enabled: Theme.animEnabled; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }
        }

        Behavior on color { enabled: Theme.animEnabled; ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { enabled: Theme.animEnabled; ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { enabled: Theme.animEnabled; NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

        Image {
            id: appImg
            anchors.centerIn: parent
            width: root.iconPx
            height: root.iconPx
            visible: root.windowVisible && root.iconSource !== "" && status === Image.Ready
            source: root.windowVisible ? root.iconSource : ""
            sourceSize.width: root.iconPx * 2
            sourceSize.height: root.iconPx * 2
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
            smooth: true
        }

        ThemedIcon {
            anchors.centerIn: parent
            visible: !appImg.visible
            name: "apps"
            size: Math.round(root.iconPx * 0.85)
            color: Theme.textDim
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: DockService.launch(root.entry)
    }
}
