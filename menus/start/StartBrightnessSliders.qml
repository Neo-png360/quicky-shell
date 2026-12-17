import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Side-by-side Screen Brightness & Keyboard Backlight slider cards for StartHomePage.
RowLayout {
    id: root

    readonly property bool kbdStepped: KeyboardBacklightService.stepped

    Layout.fillWidth: true
    spacing: Theme.menuSpacing

    // ── Screen Brightness ───────────────────────────────────────
    MenuCard {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        pad: Math.round(Theme.menuPadding * 0.9)
        spacing: Math.round(Theme.menuSpacing * 0.65)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.6)

            ThemedIcon {
                name: "brightness"
                size: Theme.menuIconSize
                color: BrightnessService.available ? Theme.badgeFill : Theme.textDim
            }
            StyledText {
                text: "Brightness"
                font.weight: Font.Bold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            StyledText {
                text: BrightnessService.available
                    ? Math.round(BrightnessService.brightness * 100) + "%"
                    : "N/A"
                dim: !BrightnessService.available
                font.pixelSize: Theme.menuFontSizeSmall
            }
        }

        ThemedSlider {
            Layout.fillWidth: true
            enabled: BrightnessService.available
            from: 1; to: 100; stepSize: 1
            wheelEnabled: true
            value: BrightnessService.brightness * 100
            onMoved: v => BrightnessService.setBrightness(v / 100)
        }
    }

    // ── Keyboard Backlight ──────────────────────────────────────
    MenuCard {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        pad: Math.round(Theme.menuPadding * 0.9)
        spacing: Math.round(Theme.menuSpacing * 0.65)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.menuSpacing * 0.6)

            ThemedIcon {
                name: "kbd-backlight"
                size: Theme.menuIconSize
                color: KeyboardBacklightService.available && KeyboardBacklightService.rawValue > 0
                    ? Theme.badgeFill : Theme.textDim
                scale: kbdArea.pressed ? 0.86 : kbdArea.containsMouse ? 1.14 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.durFast; easing.type: Easing.OutBack } }

                MouseArea {
                    id: kbdArea
                    anchors.fill: parent
                    enabled: KeyboardBacklightService.available
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: KeyboardBacklightService.toggle()
                }
            }
            StyledText {
                text: "Backlight"
                font.weight: Font.Bold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            StyledText {
                text: !KeyboardBacklightService.available ? "N/A"
                    : KeyboardBacklightService.rawValue === 0 ? "Off"
                    : Math.round(KeyboardBacklightService.level * 100) + "%"
                dim: !KeyboardBacklightService.available || KeyboardBacklightService.rawValue === 0
                font.pixelSize: Theme.menuFontSizeSmall
            }
        }

        ThemedSlider {
            Layout.fillWidth: true
            enabled: KeyboardBacklightService.available
            from: 0
            to: root.kbdStepped ? KeyboardBacklightService.maxBrightness : 100
            stepSize: 1
            wheelEnabled: true
            value: root.kbdStepped
                ? KeyboardBacklightService.rawValue
                : KeyboardBacklightService.level * 100
            onMoved: v => {
                if (root.kbdStepped) KeyboardBacklightService.setRaw(v);
                else KeyboardBacklightService.setLevel(v / 100);
            }
        }
    }
}
