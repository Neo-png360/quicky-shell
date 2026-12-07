import QtQuick
import QtQuick.Layouts
import "../services"

// Segmented tab selector. `model` is a list of labels; `currentIndex` is controlled.
Rectangle {
    id: root

    property var model: []
    property int currentIndex: 0
    signal selected(int index)

    implicitHeight: Math.round(30 * Theme.fontScale)
    Layout.fillWidth: true
    radius: Theme.badgeRadius
    color: Theme.surface

    RowLayout {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 3

        Repeater {
            model: root.model

            delegate: Rectangle {
                id: tab
                required property var modelData
                required property int index
                readonly property bool current: index === root.currentIndex

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Math.max(2, Theme.badgeRadius - 2)
                color: current ? Theme.badgeFill : tabMouse.containsMouse ? Theme.surfaceHover : "transparent"

                Behavior on color {
                    ColorAnimation { duration: Theme.durFast }
                }

                StyledText {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 4)
                    horizontalAlignment: Text.AlignHCenter
                    text: tab.modelData
                    color: tab.current ? Theme.badgeFg : Theme.textDim
                    font.pixelSize: Theme.menuFontSizeSmall
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(tab.index)
                }
            }
        }
    }
}
