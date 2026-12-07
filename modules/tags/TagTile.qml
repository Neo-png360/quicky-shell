import QtQuick
import "../../services"

// One blocky numbered MangoWM tag tile (delegate of modules/TagBar.qml).
// `tag` is one entry of MangoService.tagsForMonitor():
//   { index, label, state: "empty"|"occupied"|"active"|"urgent", active, urgent, occupied, clients, exists }
Rectangle {
    id: tile

    property var tag: null
    signal activated()

    readonly property string tagState: tile.tag?.state ?? "empty"
    readonly property bool exists: tile.tag?.exists ?? false
    readonly property bool isActive: tile.tag?.active ?? false
    readonly property bool isUrgent: tile.tagState === "urgent"
    readonly property bool isEmpty: tile.tagState === "empty" && !tile.isActive
    readonly property real baseWidth: Math.round(Theme.badgeHeight * 0.78)

    readonly property color baseFill: tile.isUrgent ? Theme.urgent
                                    : tile.isActive ? Theme.accent
                                    : tile.isEmpty ? Qt.alpha(Theme.badgeFill, 0.35)
                                    : Theme.badgeFill

    // Independent scale/opacity factors so press, pulse and fades never fight over one property.
    property real pressScale: area.pressed ? 0.9 : 1.0
    property real pulse: 1.0            // driven by pulseAnim (activation)
    property real existsOpacity: tile.exists ? 1.0 : 0.2
    property real urgentFade: 1.0       // driven by urgentAnim (loop while urgent)

    implicitWidth: tile.isActive ? Math.round(tile.baseWidth * 1.25) : tile.baseWidth
    implicitHeight: Theme.badgeHeight
    // 100% roundness = circle (pill for the wider active tile).
    radius: Math.min(width, height) / 2 * Theme.tagRoundness
    color: !tile.exists ? tile.baseFill
         : area.pressed ? Qt.darker(tile.baseFill, 1.15)
         : area.containsMouse ? (tile.isEmpty ? Qt.alpha(Theme.badgeFill, 0.55) : Qt.lighter(tile.baseFill, 1.12))
         : tile.baseFill
    border.width: tile.isEmpty ? Math.max(1, Theme.borderWidth) : 0
    border.color: Theme.badgeFill
    opacity: tile.existsOpacity * tile.urgentFade
    scale: tile.pressScale * tile.pulse

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
    }
    Behavior on color {
        ColorAnimation { duration: Theme.durFast }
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
        NumberAnimation { target: tile; property: "pulse"; to: 1.14; duration: Theme.durFast; easing.type: Theme.easing }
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

    Text {
        anchors.centerIn: parent
        text: tile.tag?.label ?? ""
        // Empty tiles are mostly island background: use the island text color, dimmed.
        color: tile.isEmpty ? Theme.textDim : Theme.badgeFg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Theme.fontWeight

        Behavior on color {
            ColorAnimation { duration: Theme.durFast }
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
