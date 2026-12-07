import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "calendar"

// Big clock + month calendar. Chevrons change month; the title jumps back to today.
// The shown month resets to the current one every time the menu opens.
DropdownPopup {
    id: root

    property int shownYear: 0
    property int shownMonth: 0      // 0-based, like JS Date
    // yyyymmdd; only evaluated while visible so closed menus do zero work per second.
    readonly property int todayKey: root.visible
        ? TimeService.now.getFullYear() * 10000
          + (TimeService.now.getMonth() + 1) * 100
          + TimeService.now.getDate()
        : 0
    readonly property bool showingCurrent: root.visible
        && shownYear === TimeService.now.getFullYear()
        && shownMonth === TimeService.now.getMonth()

    function resetMonth() {
        const n = new Date();
        shownYear = n.getFullYear();
        shownMonth = n.getMonth();
    }

    function shiftMonth(delta) {
        const d = new Date(shownYear, shownMonth + delta, 1);
        shownYear = d.getFullYear();
        shownMonth = d.getMonth();
    }

    // Small square icon button used for the month chevrons.
    component IconButton: Rectangle {
        id: btn

        property string icon: ""
        signal clicked()

        implicitWidth: Math.round(Theme.menuRowHeight * 0.85)
        implicitHeight: implicitWidth
        radius: Theme.badgeRadius
        color: btnMouse.containsMouse ? Theme.surfaceHover : Theme.surface

        Behavior on color {
            ColorAnimation { duration: Theme.durFast }
        }

        ThemedIcon {
            anchors.centerIn: parent
            name: btn.icon
            size: Theme.menuIconSize
            color: Theme.text
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    property bool _holding: false
    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        TimeService.setSecondsActive(on);
        if (on)
            root.resetMonth();
    }

    panelWidth: Math.round(300 * Theme.fontScale)
    Component.onCompleted: {
        root.resetMonth();
        if (root.isOpen)
            root._hold(true);
    }
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // ── Clock ───────────────────────────────────────────────────
    StyledText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: root.visible ? Qt.formatDateTime(TimeService.now, "HH:mm:ss") : ""
        font.pixelSize: Theme.menuFontSizeHuge
        font.weight: Font.Bold
    }

    StyledText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: root.visible ? Qt.formatDateTime(TimeService.now, "dddd, d MMMM yyyy") : ""
        dim: true
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.border
    }

    // ── Month navigation ────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        IconButton {
            icon: "chevron-left"
            onClicked: root.shiftMonth(-1)
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.visible ? Qt.formatDate(new Date(root.shownYear, root.shownMonth, 1), "MMMM yyyy") : ""
            font.weight: Font.Bold
            color: titleMouse.containsMouse && !root.showingCurrent ? Theme.accent : Theme.text

            MouseArea {
                id: titleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.showingCurrent ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: root.resetMonth()
            }
        }

        IconButton {
            icon: "chevron-right"
            onClicked: root.shiftMonth(1)
        }
    }

    MonthGrid {
        Layout.fillWidth: true
        active: root.isOpen || root.visible
        year: root.shownYear
        month: root.shownMonth
        todayKey: root.todayKey
    }
}
