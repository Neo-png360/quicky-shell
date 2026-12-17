import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Power profile picker dropdown (Power Efficient / Balanced / Performance)
// backed by PowerProfileService (tlp-pd / power-profiles-daemon).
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

    // ── 1. Top Power Profile Banner (Badge fill) ────────────────
    MenuBanner {
        icon: PowerProfileService.icon
        title: "Power Profile"
        subtitle: PowerProfileService.backend !== ""
            ? "Managed by " + PowerProfileService.backend
            : "No backend detected"
        valueText: PowerProfileService.profile === "power-saver" ? "Efficient"
            : (PowerProfileService.shortLabels[PowerProfileService.profile] ?? "")
    }

    // ── 2. Mode Selector Card ───────────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.75)

        SectionHeader { text: "Mode" }

        Repeater {
            model: PowerProfileService.profiles

            delegate: MenuButton {
                required property string modelData
                readonly property bool isActive: modelData === PowerProfileService.profile

                Layout.fillWidth: true
                icon: PowerProfileService.icons[modelData] ?? "power-balanced"
                text: PowerProfileService.labels[modelData] ?? modelData
                trailingText: modelData === "performance" && PowerProfileService.degraded !== "" ? "Limited" : ""
                trailingIcon: isActive ? "check" : ""
                highlighted: isActive
                onClicked: {
                    PowerProfileService.set(modelData);
                    root.close();
                }
            }
        }

        StyledText {
            visible: PowerProfileService.available && PowerProfileService.descriptions[PowerProfileService.profile] !== undefined
            Layout.fillWidth: true
            text: PowerProfileService.descriptions[PowerProfileService.profile] ?? ""
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }

        StyledText {
            visible: PowerProfileService.degraded !== ""
            Layout.fillWidth: true
            text: "Performance limited: " + PowerProfileService.degraded
            color: Theme.urgent
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }

        StyledText {
            visible: !PowerProfileService.available
            Layout.fillWidth: true
            text: "No power profile daemon found (install tlp-pd or power-profiles-daemon)."
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }
}
