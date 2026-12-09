import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"
import "calendar"

// Noctalia-inspired calendar & weather panel:
//   1. Top date banner (Badge fill)
//   2. Month calendar card (Card background) with < today > controls and circular today badge
//   3. Clean weather report card (Card background) with 5-day forecast
DropdownPopup {
    id: root

    property int shownYear: 0
    property int shownMonth: 0      // 0-based, like JS Date
    readonly property int todayKey: root.visible
        ? TimeService.now.getFullYear() * 10000
          + (TimeService.now.getMonth() + 1) * 100
          + TimeService.now.getDate()
        : 0
    readonly property bool showingCurrent: root.visible
        && shownYear === TimeService.now.getFullYear()
        && shownMonth === TimeService.now.getMonth()
    readonly property string shownTitle: root.visible
        ? Qt.formatDate(new Date(root.shownYear, root.shownMonth, 1), "MMMM yyyy").toUpperCase()
        : ""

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

    // Circular outlined navigation button (< 📅 >).
    component CircleButton: Rectangle {
        id: btn

        property string icon: ""
        property bool active: false
        signal clicked()

        implicitWidth: Math.round(Theme.menuRowHeight * 0.82)
        implicitHeight: implicitWidth
        radius: implicitHeight / 2
        color: btn.active ? Theme.accent
             : btnMouse.containsMouse ? Theme.surfaceHover : "transparent"
        border.width: 1
        border.color: btn.active ? Theme.accent : Theme.border

        Behavior on color { ColorAnimation { duration: Theme.durFast } }

        ThemedIcon {
            anchors.centerIn: parent
            name: btn.icon
            size: Math.round(Theme.menuIconSize * 0.85)
            color: btn.active ? Theme.contrastOn(Theme.accent) : Theme.text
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
        if (on) {
            root.resetMonth();
            WeatherService.ensureFresh();
        }
    }

    panelWidth: Math.round(330 * Theme.fontScale)
    Component.onCompleted: {
        root.resetMonth();
        if (root.isOpen)
            root._hold(true);
    }
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // ── 1. Top Date Banner (Badge fill) ─────────────────────────
    MenuCard {
        fill: Theme.badgeFill
        showBorder: false
        pad: Math.round(Theme.menuPadding * 0.9)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.menuSpacing

            StyledText {
                text: root.visible ? Qt.formatDateTime(TimeService.now, "d") : ""
                color: Theme.badgeFg
                font.pixelSize: Math.round(Theme.menuFontSizeHuge * 1.25)
                font.weight: Font.Bold
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                RowLayout {
                    spacing: Math.round(6 * Theme.fontScale)

                    StyledText {
                        text: root.visible ? Qt.formatDateTime(TimeService.now, "MMMM").toUpperCase() : ""
                        color: Theme.badgeFg
                        font.pixelSize: Theme.menuFontSizeLarge
                        font.weight: Font.Bold
                    }
                    StyledText {
                        text: root.visible ? Qt.formatDateTime(TimeService.now, "yyyy") : ""
                        color: Qt.alpha(Theme.badgeFg, 0.72)
                        font.pixelSize: Theme.menuFontSize
                        font.weight: Font.Bold
                    }
                }

                StyledText {
                    text: root.visible ? Qt.formatDateTime(TimeService.now, "dddd") : ""
                    color: Qt.alpha(Theme.badgeFg, 0.72)
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
        }
    }

    // ── 2. Calendar Card (Card background) ──────────────────────
    MenuCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * Theme.fontScale)

            StyledText {
                text: root.shownTitle
                font.weight: Font.Bold
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.border
            }

            CircleButton {
                icon: "chevron-left"
                onClicked: root.shiftMonth(-1)
            }
            CircleButton {
                icon: "calendar"
                active: !root.showingCurrent
                onClicked: root.resetMonth()
            }
            CircleButton {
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

    // ── 3. Weather Card (Card background, no background image) ──
    WeatherCard {}
}
