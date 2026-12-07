import QtQuick
import QtQuick.Layouts
import "../services"

// Small uppercase caption + optional hairline, used to group menu content.
ColumnLayout {
    id: root

    property string text: ""
    property bool showLine: true

    spacing: 4
    Layout.fillWidth: true

    StyledText {
        text: root.text.toUpperCase()
        dim: true
        font.pixelSize: Theme.menuFontSizeSmall
        font.weight: Font.Bold
        font.letterSpacing: 1.2
        Layout.fillWidth: true
    }

    Rectangle {
        visible: root.showLine
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.border
    }
}
