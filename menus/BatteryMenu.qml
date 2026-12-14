import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Battery details (UPower) + quick power-profile switch (tlp-pd or power-profiles-daemon).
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

    // ── 1. Top Battery Banner (Badge fill; urgent when low) ─────
    MenuBanner {
        icon: BatteryService.icon
        title: "Battery"
        subtitle: BatteryService.stateText || "Power status"
        valueText: Math.round(BatteryService.percent) + "%"
        fill: BatteryService.low ? Theme.urgent : Theme.badgeFill
        fg: BatteryService.low ? Theme.contrastOn(Theme.urgent) : Theme.badgeFg
    }

    // ── 2. Charge Card ──────────────────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader { text: "Charge" }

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
    }

    // ── 3. Power Profile Card (TLP / tlp-pd or PPD) ─────────────
    MenuCard {
        visible: PowerProfileService.available
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader {
            text: PowerProfileService.backend !== "" ? "Power profile · " + PowerProfileService.backend : "Power profile"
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
}
