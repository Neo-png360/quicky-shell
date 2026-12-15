import QtQuick
import QtQuick.Layouts
import "../services"

// Rounded dark floating pill. Root type of every bar island (modules/*.qml) and of
// SystemStatusGroup. The module-contract properties below are injected by bar/BarSection.qml.
Item {
    id: root

    // ── Module contract (set by BarSection) ─────────────────────
    property string screenName: ""     // ShellScreen.name of the bar this island lives in
    property var barWindow: null       // the bar PanelWindow (for popup anchoring)
    property bool shown: true          // false = island takes no space in the bar

    // ── Appearance ──────────────────────────────────────────────
    property real padding: Theme.islandPadding
    property real spacing: connectedPill ? 0 : Theme.badgeSpacing
    property bool square: false        // width == height (single-button islands)
    property bool connectedPill: false // merges child badges into one continuous pill
    default property alias content: row.data

    implicitHeight: Theme.barHeight
    implicitWidth: square ? Theme.barHeight : row.implicitWidth + padding * 2
    clip: true

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.islandRadius
        color: Theme.islandBg
        border.width: Theme.borderWidth
        border.color: Theme.islandBorder

        Behavior on color {
            ColorAnimation { duration: Theme.durNormal }
        }

        FrostSheen { strength: Theme.islandFrostStrength }
    }

    Rectangle {
        visible: root.connectedPill && row.implicitWidth > 0
        anchors.centerIn: parent
        width: row.width
        height: Theme.badgeHeight
        radius: Theme.barItemRadius
        color: Theme.badgeFill

        Behavior on color {
            ColorAnimation { duration: Theme.durFast }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }
}
