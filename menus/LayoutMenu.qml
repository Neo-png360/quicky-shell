import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Keyboard layout picker backed by LayoutService (one row per configured layout).
DropdownPopup {
    id: root

    // ── 1. Top Keyboard Banner (Badge fill) ─────────────────────
    MenuBanner {
        icon: "keyboard"
        title: "Keyboard"
        subtitle: !LayoutService.live ? "Layout switching off"
                : (LayoutService.reportedLayout || "Active layout")
        valueText: LayoutService.currentLabel
    }

    // ── 2. Layouts Card ─────────────────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.75)

        SectionHeader { text: "Layouts" }

        Repeater {
            model: LayoutService.layouts

            delegate: MenuButton {
                required property var modelData
                required property int index

                Layout.fillWidth: true
                icon: "keyboard"
                text: modelData.label
                trailingText: modelData.xkb
                highlighted: index === LayoutService.currentIndex
                onClicked: {
                    LayoutService.switchTo(index);
                    root.close();
                }
            }
        }

        // What MangoWM actually reports; switching only works for layouts listed in
        // mango's `xkb_rules_layout` (same order as keyboardLayouts in config.json).
        StyledText {
            Layout.fillWidth: true
            text: !LayoutService.live ? "Layout switching is off — enable it in Settings → System"
                : !MangoService.available ? "MangoWM is not reachable (mmsg)"
                : "MangoWM reports: " + (LayoutService.reportedLayout || "unknown")
                  + (LayoutService.currentIndex < 0 ? " — not in your list; check xkb_rules_layout in mango" : "")
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }
}
