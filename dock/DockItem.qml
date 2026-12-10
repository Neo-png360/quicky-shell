import QtQuick
import "../services"
import "../components"

// Single rounded square app tile inside the bottom App Dock, with hover lift and name tooltip.
Item {
    id: root

    property var entry: null
    property int tileSize: DockService.tileSize

    readonly property string iconSource: AppService.iconSource(root.entry)
    readonly property int iconPx: Math.round(tileSize * 0.62)
    readonly property bool hovered: area.containsMouse

    implicitWidth: tileSize
    implicitHeight: tileSize
    width: tileSize
    height: tileSize
    z: hovered ? 10 : 1

    // Floating app-name tooltip right above the hovered tile.
    Rectangle {
        id: tip
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: card.top
        anchors.bottomMargin: Math.round(8 * Theme.fontScale)
        implicitWidth: tipText.implicitWidth + Math.round(14 * Theme.fontScale)
        implicitHeight: tipText.implicitHeight + Math.round(6 * Theme.fontScale)
        radius: Math.max(6, Theme.badgeRadius - 2)
        color: Theme.menuBg
        border.width: Theme.thinBorderWidth
        border.color: Theme.menuBorder
        opacity: root.hovered && tipText.text !== "" ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }

        StyledText {
            id: tipText
            anchors.centerIn: parent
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
            Behavior on y { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }
        }

        Behavior on color { ColorAnimation { duration: Theme.durFast } }
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }
        Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

        Image {
            id: appImg
            anchors.centerIn: parent
            width: root.iconPx
            height: root.iconPx
            visible: root.iconSource !== "" && status === Image.Ready
            source: root.iconSource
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
