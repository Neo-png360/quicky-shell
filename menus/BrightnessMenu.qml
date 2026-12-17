import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Screen brightness slider backed by BrightnessService (brightnessctl).
DropdownPopup {
    id: root

    panelWidth: Math.round(300 * Theme.fontScale)

    Component.onCompleted: if (root.isOpen) { BrightnessService.refresh(); KeyboardBacklightService.refresh(); }
    onIsOpenChanged: {
        if (isOpen) {
            BrightnessService.refresh();
            KeyboardBacklightService.refresh();
        }
    }

    // ── 1. Top Brightness Banner (Badge fill) ───────────────────
    MenuBanner {
        icon: "brightness"
        title: "Brightness"
        subtitle: BrightnessService.device || "Display backlight"
        valueText: BrightnessService.available ? Math.round(BrightnessService.brightness * 100) + "%" : "N/A"
    }

    // ── 2. Display Backlight Card ───────────────────────────────
    MenuCard {
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader { text: "Display" }

        SliderRow {
            Layout.fillWidth: true
            enabled: BrightnessService.available
            label: "Screen"
            from: 1
            to: 100
            stepSize: 1
            wheelEnabled: true
            value: BrightnessService.brightness * 100
            formatter: v => Math.round(v) + "%"
            onMoved: v => BrightnessService.setBrightness(v / 100)
        }

        StyledText {
            visible: !BrightnessService.available
            Layout.fillWidth: true
            text: "No controllable backlight found (needs brightnessctl)."
            dim: true
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    // ── 3. Keyboard Backlight Card (shown when LED exists) ──────
    MenuCard {
        visible: KeyboardBacklightService.available
        spacing: Math.round(Theme.menuSpacing * 0.85)

        SectionHeader { text: "Keyboard" }

        SliderRow {
            Layout.fillWidth: true
            label: "Backlight"
            from: 0
            to: KeyboardBacklightService.stepped ? KeyboardBacklightService.maxBrightness : 100
            stepSize: 1
            wheelEnabled: true
            value: KeyboardBacklightService.stepped
                ? KeyboardBacklightService.rawValue
                : KeyboardBacklightService.level * 100
            formatter: v => Math.round(v) === 0 ? "Off"
                : Math.round((KeyboardBacklightService.stepped
                    ? v / Math.max(1, KeyboardBacklightService.maxBrightness) : v / 100) * 100) + "%"
            onMoved: v => {
                if (KeyboardBacklightService.stepped) KeyboardBacklightService.setRaw(v);
                else KeyboardBacklightService.setLevel(v / 100);
            }
        }
    }
}
