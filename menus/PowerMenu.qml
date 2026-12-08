import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Session actions from PowerService. Actions flagged `confirm` arm on the first click
// (red "Click again to …" row) and run on a second click within 3 s.
DropdownPopup {
    id: root

    property string armedId: ""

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

    panelWidth: Math.round(280 * Theme.fontScale)

    Timer {
        id: disarmTimer
        interval: 3000
        onTriggered: root.armedId = ""
    }

    property bool _holding: false
    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        PowerProfileService.setMenuOpen(on);
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: {
        root._hold(root.isOpen);
        if (!root.isOpen)
            root.disarm();
    }
    Component.onDestruction: root._hold(false)

    // ── Power profile (power-profiles-daemon; hidden if unavailable) ──
    ColumnLayout {
        visible: PowerProfileService.available
        Layout.fillWidth: true
        spacing: 6

        SectionHeader {
            Layout.fillWidth: true
            text: "Power profile"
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

        SectionHeader {
            Layout.fillWidth: true
            Layout.topMargin: 4
            text: "Session"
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
            highlighted: armed           // highlighted + danger = urgent-colored row
            onClicked: root.activate(modelData)
        }
    }

    StyledText {
        visible: !PowerService.live
        Layout.fillWidth: true
        text: "Dry run — nothing is executed. Enable livePower in config.json"
        dim: true
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
    }
}
