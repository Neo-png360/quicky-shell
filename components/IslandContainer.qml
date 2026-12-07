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
    property real spacing: Theme.badgeSpacing
    property bool square: false        // width == height (single-button islands)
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
    }

    // Frosted-glass sheen when "Compositor Blur" is on.
    Rectangle {
        anchors.fill: parent
        radius: Theme.islandRadius
        visible: Theme.frosted
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.frostTint }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }
}
