import QtQuick
import QtQuick.Layouts
import "../services"

// Inner rounded tile (badge fill by default) with optional icon + text and
// hover/press animations. Extra children are appended after the icon/text.
Rectangle {
    id: root

    property string text: ""
    property string icon: ""                 // icon name from the active pack
    property color fill: Theme.badgeFill
    property color fg: Theme.badgeFg
    property bool square: false              // icon-only square tile
    property bool connected: false           // hosted inside a connectedPill IslandContainer
    property bool interactive: true
    property real minWidth: 0
    property real maxTextWidth: 0            // > 0 elides long text
    property int fontSize: Theme.fontSize
    property real hPadding: Theme.badgePadding
    property real contentSpacing: Math.round(Theme.badgeHeight * 0.18)
    readonly property alias hovered: mouse.containsMouse
    readonly property alias pressed: mouse.pressed
    default property alias extra: row.data

    signal clicked(var mouse)
    signal scrolled(var wheel)

    implicitHeight: Theme.badgeHeight
    implicitWidth: square
        ? (connected ? implicitHeight + Math.round(Theme.badgeSpacing * 0.8) : implicitHeight)
        : Math.max(minWidth, row.implicitWidth + hPadding * 2)
    radius: Theme.barItemRadius
    color: !enabled ? (connected ? "transparent" : Qt.alpha(fill, 0.28))
         : pressed ? Qt.darker(fill, 1.15)
         : hovered ? Qt.lighter(fill, 1.12)
         : (connected && fill === Theme.badgeFill ? "transparent" : fill)
    scale: !interactive || connected ? 1.0 : pressed ? 0.93 : hovered ? 1.04 : 1.0

    Behavior on color {
        ColorAnimation { duration: Theme.durFast }
    }
    Behavior on scale {
        NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.contentSpacing

        ThemedIcon {
            visible: root.icon !== ""
            name: root.icon
            color: root.fg
            size: Theme.iconSize
        }

        Text {
            visible: root.text !== ""
            text: root.text
            color: root.fg
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Theme.fontWeight
            Layout.maximumWidth: root.maxTextWidth > 0 ? root.maxTextWidth : Number.POSITIVE_INFINITY
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive && root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => root.clicked(event)
        onWheel: event => root.scrolled(event)
    }
}
