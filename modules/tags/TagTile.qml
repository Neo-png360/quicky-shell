import QtQuick
import "../../services"

// One MangoWM tag drawn as a dot, no number (delegate of modules/TagBar.qml).
// The primary focused tag is drawn by TagBar's walking ball; secondary simultaneously-viewed
// tags use badge fill, occupied tags (with open windows) use tagOccupied, and empty tags use
// tagEmpty.
// `tag` is one entry of MangoService.tagsForMonitor():
//   { index, label, state: "empty"|"occupied"|"active"|"urgent", active, urgent, occupied, clients, exists }
Item {
    id: tile

    property var tag: null
    property real slotSize: Math.max(10, Math.round(Theme.badgeHeight * 0.62))
    property bool isPrimaryActive: false
    property real ballProximity: 0      // 1 while the walking ball is directly over this dot
    signal activated()

    readonly property string tagState: tile.tag?.state ?? "empty"
    readonly property bool exists: tile.tag?.exists ?? false
    readonly property bool isActive: tile.tag?.active ?? false
    readonly property bool isSecondaryActive: tile.isActive && !tile.isPrimaryActive
    readonly property bool isUrgent: tile.tagState === "urgent"
    readonly property bool isOccupied: tile.tag?.occupied ?? false

    readonly property real dotSize: Math.max(6, Math.round(Theme.badgeHeight * 0.32))
    readonly property real occupiedDotSize: Math.round(dotSize * 1.2)

    readonly property color baseFill: tile.isUrgent ? Theme.urgent
                                    : tile.isSecondaryActive ? Theme.badgeFill
                                    : tile.isOccupied ? Theme.tagOccupied
                                    : Theme.tagEmpty

    // Independent scale/opacity factors so press, ripple and fades never fight over one property.
    property real pressScale: area.pressed ? 0.85 : 1.0
    property real existsOpacity: tile.exists ? 1.0 : 0.25
    property real urgentFade: 1.0       // driven by urgentAnim (loop while urgent)

    // Constant slot width (matches the walking ball), so the row never shifts on focus changes.
    implicitWidth: tile.slotSize
    implicitHeight: Theme.badgeHeight
    opacity: tile.existsOpacity * tile.urgentFade

    Rectangle {
        id: dot

        property real size: tile.isSecondaryActive ? tile.slotSize
                          : area.containsMouse ? Math.round(tile.dotSize * 1.35)
                          : tile.isOccupied ? tile.occupiedDotSize
                          : tile.dotSize

        anchors.centerIn: parent
        width: dot.size
        height: dot.size
        // 100% roundness = circle, 0% = square dot.
        radius: dot.size / 2 * Theme.tagRoundness
        color: area.pressed ? Qt.darker(tile.baseFill, 1.15)
             : area.containsMouse && !tile.isSecondaryActive
               ? (tile.isOccupied || tile.isUrgent ? Qt.lighter(tile.baseFill, 1.15) : Theme.text)
             : tile.baseFill
        scale: tile.pressScale * (1 + 0.25 * tile.ballProximity)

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

    // Breathing opacity while the tag is urgent.
    SequentialAnimation {
        id: urgentAnim
        running: tile.visible && tile.isUrgent && Theme.animEnabled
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
