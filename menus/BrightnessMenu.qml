import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Screen brightness slider backed by BrightnessService (brightnessctl).
DropdownPopup {
    id: root

    panelWidth: Math.round(300 * Theme.fontScale)

    Component.onCompleted: if (root.isOpen) BrightnessService.refresh()
    onIsOpenChanged: {
        if (isOpen)
            BrightnessService.refresh();
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(Theme.menuSpacing * 0.6)

        ThemedIcon {
            name: "brightness"
            color: Theme.text
            size: Theme.menuIconSize
        }
        StyledText {
            text: "Brightness"
            font.weight: Font.Bold
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: BrightnessService.device
            dim: true
            elide: Text.ElideLeft
            font.pixelSize: Theme.menuFontSizeSmall
        }
    }

    SliderRow {
        Layout.fillWidth: true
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
