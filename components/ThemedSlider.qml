import QtQuick
import QtQuick.Layouts
import "../services"

// Controlled horizontal slider. It never writes `value` itself: bind `value` to your
// source of truth and update that source in `onMoved`. Scroll wheel nudges by `stepSize`.
Item {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0                  // 0 = continuous
    property color fillColor: Theme.badgeFill
    readonly property bool pressed: mouse.pressed
    readonly property real shownValue: mouse.pressed ? dragValue : value
    property real dragValue: value

    signal moved(real value)                   // live, while dragging / scrolling
    signal released(real value)                // once, when the drag ends

    implicitHeight: Math.round(22 * Theme.fontScale)
    implicitWidth: 160
    Layout.fillWidth: true
    opacity: enabled ? 1.0 : 0.4

    readonly property real ratio: to > from ? Math.max(0, Math.min(1, (shownValue - from) / (to - from))) : 0
    readonly property real trackHeight: Math.max(4, Math.round(height * 0.28))
    readonly property real handleSize: height

    function snap(v) {
        let r = Math.max(from, Math.min(to, v));
        if (stepSize > 0)
            r = from + Math.round((r - from) / stepSize) * stepSize;
        return r;
    }

    function valueAt(x) {
        const usable = width - handleSize;
        const t = usable > 0 ? (x - handleSize / 2) / usable : 0;
        return snap(from + Math.max(0, Math.min(1, t)) * (to - from));
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: root.handleSize / 2
        width: root.width - root.handleSize
        height: root.trackHeight
        radius: height / 2
        color: Theme.surfaceHover

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: parent.radius
            color: root.fillColor

            Behavior on width {
                enabled: !mouse.pressed
                NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
            }
        }
    }

    Rectangle {
        id: handle
        width: root.handleSize
        height: root.handleSize
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: (root.width - root.handleSize) * root.ratio
        color: Theme.text
        border.width: 2
        border.color: root.fillColor
        scale: mouse.pressed ? 1.12 : mouse.containsMouse ? 1.05 : 1.0

        Behavior on x {
            enabled: !mouse.pressed
            NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        onPressed: event => {
            root.dragValue = root.valueAt(event.x);
            root.moved(root.dragValue);
        }
        onPositionChanged: event => {
            if (!pressed)
                return;
            const v = root.valueAt(event.x);
            if (v !== root.dragValue) {
                root.dragValue = v;
                root.moved(v);
            }
        }
        onReleased: root.released(root.dragValue)
        onWheel: event => {
            if (event.angleDelta.y === 0)
                return;
            const step = root.stepSize > 0 ? root.stepSize : (root.to - root.from) / 20;
            const v = root.snap(root.value + (event.angleDelta.y > 0 ? step : -step));
            root.moved(v);
            root.released(v);
        }
    }
}
