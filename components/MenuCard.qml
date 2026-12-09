import QtQuick
import QtQuick.Layouts
import "../services"

// Rounded inner widget card inside floating popup windows (tinted by colorCardBg).
Rectangle {
    id: root

    property real pad: Theme.menuPadding
    property real spacing: Theme.menuSpacing
    property color fill: Theme.cardBg
    property bool showBorder: true
    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: body.implicitHeight + root.pad * 2
    radius: Math.max(8, Theme.menuRadius)
    color: root.fill
    border.width: root.showBorder ? Theme.thinBorderWidth : 0
    border.color: Theme.border

    Behavior on color {
        ColorAnimation { duration: Theme.durNormal }
    }

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: root.spacing
    }
}
