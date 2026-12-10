import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Battery details (UPower) + quick power-profile switch (power-profiles-daemon).
DropdownPopup {
    id: root

    panelWidth: Math.round(300 * Theme.fontScale)

    property bool _holding: false
    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        PowerProfileService.setMenuOpen(on);
    }

    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        ThemedIcon {
            name: BatteryService.icon
            color: BatteryService.low ? Theme.urgent : Theme.text
            size: Theme.menuIconSize
        }
        StyledText {
            text: Math.round(BatteryService.percent) + "%"
            font.pixelSize: Theme.menuFontSizeLarge
            font.weight: Font.Bold
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: BatteryService.stateText
            dim: true
        }
    }

    // Charge bar.
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.max(4, Math.round(6 * Theme.fontScale))
        radius: height / 2
        color: Theme.surface

        Rectangle {
            width: root.visible ? parent.width * Math.max(0, Math.min(1, BatteryService.percent / 100)) : 0
            height: parent.height
            radius: height / 2
            color: BatteryService.low ? Theme.urgent : Theme.badgeFill

            Behavior on width {
                NumberAnimation { duration: Theme.durNormal; easing.type: Theme.easing }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        dim: true
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
        text: root.visible ? ([BatteryService.timeText,
               BatteryService.watts > 0.1 ? BatteryService.watts.toFixed(1) + " W" : "",
               BatteryService.health >= 0 ? "health " + Math.round(BatteryService.health) + "%" : ""]
              .filter(s => s !== "").join(" · ") || " ") : " "
    }

    // ── Power profile (TLP / tlp-pd or power-profiles-daemon) ───
    ColumnLayout {
        visible: PowerProfileService.available
        Layout.fillWidth: true
        spacing: 6

        SectionHeader {
            Layout.fillWidth: true
            text: PowerProfileService.backend !== "" ? "Power profile (" + PowerProfileService.backend + ")" : "Power profile"
        }

        TabStrip {
            model: PowerProfileService.profiles.map(p => PowerProfileService.shortLabels[p] ?? p)
            currentIndex: PowerProfileService.profiles.indexOf(PowerProfileService.profile)
            onSelected: index => PowerProfileService.set(PowerProfileService.profiles[index])
        }
    }
}
