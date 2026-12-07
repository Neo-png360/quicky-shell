import QtQuick
import "../../services"

// One MangoWM tag drawn as a dot, no number (delegate of modules/TagBar.qml).
// The focused tag is a larger dot in the theme's badge fill (dark green on Mockup Green);
// background tags use the lighter accent color (occupied slightly larger & fuller than empty).
// `tag` is one entry of MangoService.tagsForMonitor():
//   { index, label, state: "empty"|"occupied"|"active"|"urgent", active, urgent, occupied, clients, exists }
Item {
    id: tile

    property var tag: null
    signal activated()

    readonly property string tagState: tile.tag?.state ?? "empty"
    readonly property bool exists: tile.tag?.exists ?? false
    readonly property bool isActive: tile.tag?.active ?? false
    readonly property bool isUrgent: tile.tagState === "urgent"
    readonly property bool isEmpty: tile.tagState === "empty" && !tile.isActive

    readonly property real dotSize: Math.max(6, Math.round(Theme.badgeHeight * 0.32))
    readonly property real occupiedDotSize: Math.round(dotSize * 1.2)
    readonly property real activeDotSize: Math.max(10, Math.round(Theme.badgeHeight * 0.62))

    readonly property color baseFill: tile.isUrgent ? Theme.urgent
                                    : tile.isActive ? Theme.badgeFill
                                    : tile.isEmpty ? Qt.alpha(Theme.accent, 0.55)
                                    : Theme.accent

    // Independent scale/opacity factors so press, pulse and fades never fight over one property.
    property real pressScale: area.pressed ? 0.85 : 1.0
    property real pulse: 1.0            // driven by pulseAnim (activation)
    property real existsOpacity: tile.exists ? 1.0 : 0.25
    property real urgentFade: 1.0       // driven by urgentAnim (loop while urgent)

    // Constant slot width (the largest dot), so the row never shifts when the focus moves.
    implicitWidth: tile.activeDotSize
    implicitHeight: Theme.badgeHeight
    opacity: tile.existsOpacity * tile.urgentFade

    Rectangle {
        id: dot

        property real size: tile.isActive ? tile.activeDotSize
                          : area.containsMouse ? Math.round(tile.dotSize * 1.35)
                          : !tile.isEmpty ? tile.occupiedDotSize
                          : tile.dotSize

        anchors.centerIn: parent
        width: dot.size
        height: dot.size
        // 100% roundness = circle, 0% = square dot.
        radius: dot.size / 2 * Theme.tagRoundness
        color: area.pressed ? Qt.darker(tile.baseFill, 1.15)
             : area.containsMouse && !tile.isActive ? Qt.lighter(tile.baseFill, 1.15)
             : tile.baseFill
        scale: tile.pressScale * tile.pulse

        Behavior on size {
            NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.durFast }
        }
    }

    Behavior on pressScale {
        NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing }
    }
    Behavior on existsOpacity {
        NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
    }

    onIsActiveChanged: {
        if (tile.isActive && Theme.animEnabled)
            pulseAnim.restart();
    }

    // Short "pop" when the tag becomes active.
    SequentialAnimation {
        id: pulseAnim
        NumberAnimation { target: tile; property: "pulse"; to: 1.18; duration: Theme.durFast; easing.type: Theme.easing }
        NumberAnimation { target: tile; property: "pulse"; to: 1.0; duration: Theme.durNormal; easing.type: Theme.easing }
    }

    // Breathing opacity while the tag is urgent.
    SequentialAnimation {
        id: urgentAnim
        running: tile.isUrgent && Theme.animEnabled
        loops: Animation.Infinite
        NumberAnimation { target: tile; property: "urgentFade"; to: 0.45; duration: Theme.dur(650); easing.type: Easing.InOutSine }
        NumberAnimation { target: tile; property: "urgentFade"; to: 1.0; duration: Theme.dur(650); easing.type: Easing.InOutSine }
        onRunningChanged: {
            if (!running)
                tile.urgentFade = 1.0;
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: tile.exists
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.activated()
    }
}
