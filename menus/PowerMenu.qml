import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Power dropdown matching CalendarMenu's card language:
//   1. Top Power banner (Badge fill) with user/host + uptime
//   2. Power profile card (Card background; shown when tlp-pd or power-profiles-daemon is available)
//   3. Session actions card (Card background) with two-click confirm for destructive actions
DropdownPopup {
    id: root

    property string armedId: ""
    property bool _holding: false
    readonly property string subtitle: {
        const who = SystemInfoService.userHost;
        const up = SystemInfoService.uptime;
        if (who && up) return who + " · up " + up;
        return who || (up ? "Up " + up : "Session & power");
    }

    function disarm() {
        armedId = "";
        disarmTimer.stop();
    }

    function activate(action) {
        if (action.confirm && armedId !== action.id) {
            armedId = action.id;
            disarmTimer.restart();
            return;
        }
        disarm();
        PowerService.run(action.id);
        root.close();
    }

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        PowerProfileService.setMenuOpen(on);
        if (on)
            SystemInfoService.refresh();
    }

    panelWidth: Math.round(300 * Theme.fontScale)

    Timer {
        id: disarmTimer
        interval: 3000
        onTriggered: root.armedId = ""
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: {
        root._hold(root.isOpen);
        if (!root.isOpen)
            root.disarm();
    }
    Component.onDestruction: root._hold(false)

    // ── 1. Top Power Banner (Badge fill, matching CalendarMenu) ─
    MenuCard {
        fill: Theme.badgeFill
        showBorder: false
        pad: Math.round(Theme.menuPadding * 0.9)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.menuSpacing

            Rectangle {
                implicitWidth: Math.round(38 * Theme.fontScale)
                implicitHeight: implicitWidth
                radius: implicitHeight / 2
                color: Qt.alpha(Theme.badgeFg, 0.14)

                ThemedIcon {
                    anchors.centerIn: parent
                    name: "power"
                    size: Math.round(20 * Theme.fontScale)
                    color: Theme.badgeFg
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                StyledText {
                    text: "POWER"
                    color: Theme.badgeFg
                    font.pixelSize: Theme.menuFontSizeLarge
                    font.weight: Font.Bold
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.subtitle
                    color: Qt.alpha(Theme.badgeFg, 0.74)
                    font.pixelSize: Theme.menuFontSizeSmall
                    elide: Text.ElideRight
                }
            }
        }
    }

    // ── 2. Power Profile Card (Card background; laptops / TLP / PPD) ─
    MenuCard {
        visible: PowerProfileService.available
        spacing: Math.round(Theme.menuSpacing * 0.85)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * Theme.fontScale)

            StyledText {
                text: PowerProfileService.backend !== "" ? "POWER PROFILE · " + PowerProfileService.backend : "POWER PROFILE"
                font.weight: Font.Bold
                font.pixelSize: Theme.menuFontSizeSmall
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.border
            }
        }

        TabStrip {
            model: PowerProfileService.profiles.map(p => PowerProfileService.shortLabels[p] ?? p)
            currentIndex: PowerProfileService.profiles.indexOf(PowerProfileService.profile)
            onSelected: index => PowerProfileService.set(PowerProfileService.profiles[index])
        }

        StyledText {
            visible: PowerProfileService.degraded !== ""
            Layout.fillWidth: true
            text: "Performance limited: " + PowerProfileService.degraded
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    // ── 3. Session Actions Card (Card background) ───────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.7)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * Theme.fontScale)

            StyledText {
                text: "SESSION"
                font.weight: Font.Bold
                font.pixelSize: Theme.menuFontSizeSmall
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.border
            }
        }

        Repeater {
            model: PowerService.actions

            delegate: MenuButton {
                required property var modelData
                readonly property bool armed: root.armedId === modelData.id

                Layout.fillWidth: true
                icon: modelData.icon
                text: armed ? "Click again to " + String(modelData.label).toLowerCase() : modelData.label
                danger: armed
                highlighted: armed
                onClicked: root.activate(modelData)
            }
        }

        StyledText {
            visible: !PowerService.live
            Layout.fillWidth: true
            text: "Dry run — nothing is executed. Enable livePower in Settings → System"
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }
}
