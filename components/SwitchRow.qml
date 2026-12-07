import QtQuick
import QtQuick.Layouts
import "../services"

// Label (+ optional description) with a ThemedSwitch on the right. Controlled.
RowLayout {
    id: root

    property string label: ""
    property string description: ""
    property bool checked: false
    signal toggled(bool checked)

    spacing: Theme.menuSpacing
    Layout.fillWidth: true

    ColumnLayout {
        spacing: 1
        Layout.fillWidth: true

        StyledText {
            text: root.label
            Layout.fillWidth: true
        }
        StyledText {
            visible: root.description !== ""
            text: root.description
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
            Layout.fillWidth: true
        }
    }

    ThemedSwitch {
        checked: root.checked
        onToggled: c => root.toggled(c)
    }
}
