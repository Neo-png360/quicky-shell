import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../services"
import "../../components"

// Compact top-bar pill volume slider for SpotifyMenu (speaker icon + fill bar + percentage).
// Supports click, horizontal drag, and scroll wheel.
ClippingRectangle {
    id: root

    property real value: 1.0            // 0..1
    signal moved(real value)

    readonly property real shown: dragArea.pressed ? dragVal : Math.max(0, Math.min(1, value))
    readonly property string iconName: shown <= 0.005 ? "speaker-mute"
        : shown < 0.35 ? "speaker-low" : "speaker"
    property real dragVal: value

    function _setFromX(px) {
        const v = Math.max(0, Math.min(1, px / Math.max(1, width)));
        dragVal = v;
        root.moved(Math.round(v * 100) / 100);
    }

    implicitWidth: Math.round(132 * Theme.fontScale)
    implicitHeight: Math.round(26 * Theme.fontScale)
    radius: implicitHeight / 2
    color: Theme.surface

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.shown
        color: Theme.badgeFill

        Behavior on width {
            enabled: !dragArea.pressed
            NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(9 * Theme.fontScale)
        anchors.rightMargin: Math.round(9 * Theme.fontScale)
        spacing: Math.round(6 * Theme.fontScale)

        ThemedIcon {
            name: root.iconName
            size: Math.round(14 * Theme.fontScale)
            color: root.shown > 0.16 ? Theme.badgeFg : Theme.text
        }

        Item { Layout.fillWidth: true }

        StyledText {
            text: Math.round(root.shown * 100) + "%"
            font.pixelSize: Theme.menuFontSizeSmall
            font.weight: Font.Bold
            color: root.shown > 0.72 ? Theme.badgeFg : Theme.text
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root._setFromX(mouse.x)
        onPositionChanged: mouse => { if (pressed) root._setFromX(mouse.x); }
        onWheel: wheel => {
            if (wheel.angleDelta.y === 0)
                return;
            const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            const next = Math.max(0, Math.min(1, root.value + delta));
            root.moved(Math.round(next * 100) / 100);
        }
    }
}
